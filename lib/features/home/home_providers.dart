import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/notification_service.dart';
import '../../models/recomendacao.dart';
import '../../providers/auth_provider.dart';
import '../../providers/repository_providers.dart';
import '../../repositories/recommendations_repository.dart';

/// Estado do feed de recomendações RECEBIDAS na Home, com atualização
/// otimista de curtidas (RN-009 já é garantido pelo backend).
class HomeFeedNotifier extends AsyncNotifier<List<Recomendacao>> {
  late RecommendationsRepository _repo;

  @override
  Future<List<Recomendacao>> build() async {
    _repo = ref.watch(recommendationsRepositoryProvider);
    final feed = await _repo.feed();
    return feed.recebidas;
  }

  /// Curtir/descurtir com atualização otimista; reverte se a chamada falhar.
  Future<void> toggleLike(int recomendacaoId) async {
    final current = state.value;
    if (current == null) return;
    final index = current.indexWhere((r) => r.id == recomendacaoId);
    if (index == -1) return;

    final original = current[index];
    final optimistic = original.copyWith(
      curtiuEu: !original.curtiuEu,
      curtidasCount: original.curtiuEu
          ? original.curtidasCount - 1
          : original.curtidasCount + 1,
    );
    state = AsyncData([...current]..[index] = optimistic);

    try {
      final curtiu = await _repo.toggleLike(recomendacaoId);
      final latest = state.value;
      if (latest == null) return;
      final i = latest.indexWhere((r) => r.id == recomendacaoId);
      if (i == -1) return;
      state = AsyncData([...latest]..[i] = latest[i].copyWith(curtiuEu: curtiu));
    } catch (e) {
      final latest = state.value;
      if (latest != null) {
        final i = latest.indexWhere((r) => r.id == recomendacaoId);
        if (i != -1) {
          state = AsyncData([...latest]..[i] = original);
        }
      }
      rethrow;
    }
  }
}

final homeFeedProvider =
    AsyncNotifierProvider<HomeFeedNotifier, List<Recomendacao>>(
  HomeFeedNotifier.new,
);

/// Quantidade de notificações não lidas, para o badge do sino da Home.
final unreadNotificationsCountProvider = FutureProvider.autoDispose<int>((
  ref,
) async {
  final repo = ref.watch(notificationsRepositoryProvider);
  final list = await repo.list();
  return list.where((n) => !n.lida).length;
});

/// Fica de olho em notificações novas (polling) enquanto o usuário está
/// logado e dispara uma notificação LOCAL pra cada uma (não é push remoto
/// de verdade — isso exigiria projeto/credenciais de FCM/APNs fora deste
/// ambiente). Instanciado uma vez pra vida inteira do app em `MeuApp`.
class NotificationPoller {
  NotificationPoller(this._ref);

  final Ref _ref;
  Timer? _timer;
  int _ultimoIdVisto = 0;
  bool _semeado = false;

  void start() {
    _timer = Timer.periodic(const Duration(seconds: 30), (_) => _checar());
  }

  Future<void> _checar() async {
    try {
      final auth = _ref.read(authProvider);
      if (!auth.isAuthenticated) return;

      final repo = _ref.read(notificationsRepositoryProvider);
      final lista = await repo.list();
      if (lista.isEmpty) return;

      final maiorId = lista.map((n) => n.id).reduce((a, b) => a > b ? a : b);
      if (!_semeado) {
        // Primeira checagem só marca o ponto de partida — não notifica
        // sobre o que já existia antes de o poller começar a rodar.
        _ultimoIdVisto = maiorId;
        _semeado = true;
        return;
      }

      final novas = lista.where((n) => n.id > _ultimoIdVisto && !n.lida).toList();
      for (final n in novas) {
        await NotificationService.instance.show(n);
      }
      _ultimoIdVisto = maiorId;
    } catch (_) {
      // Silencioso — a próxima checagem tenta de novo.
    }
  }

  void dispose() {
    _timer?.cancel();
  }
}

final notificationPollerProvider = Provider<NotificationPoller>((ref) {
  final poller = NotificationPoller(ref);
  poller.start();
  ref.onDispose(poller.dispose);
  return poller;
});
