import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api_client.dart';
import '../../models/notificacao.dart';
import '../../providers/repository_providers.dart';
import '../../theme/app_theme.dart';
import '../recommendation/social_widgets.dart';

/// Tela 10 — Notificações: lista recentes e marca todas como lidas ao
/// abrir a tela (RN-011).
class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  bool _loading = true;
  String? _error;
  List<Notificacao> _notifications = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final notifications = await ref.read(notificationsRepositoryProvider).list();
      if (!mounted) return;
      setState(() {
        _notifications = notifications;
        _loading = false;
      });
      // Marca como lidas depois de carregar, sem bloquear a exibição da
      // lista (o destaque visual usa o estado `lida` já carregado).
      unawaited(_markAllRead());
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = toApiException(e).message;
      });
    }
  }

  Future<void> _markAllRead() async {
    try {
      await ref.read(notificationsRepositoryProvider).markAllRead();
    } catch (_) {
      // Falha silenciosa: não é crítico para a experiência de leitura.
    }
  }

  Future<void> _delete(Notificacao n) async {
    final anteriores = _notifications;
    setState(() => _notifications = _notifications.where((x) => x.id != n.id).toList());
    try {
      await ref.read(notificationsRepositoryProvider).delete(n.id);
    } catch (e) {
      if (!mounted) return;
      setState(() => _notifications = anteriores);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(toApiException(e).message)),
      );
    }
  }

  IconData _iconFor(TipoNotificacao tipo) {
    switch (tipo) {
      case TipoNotificacao.recomendacao:
        return Icons.movie_creation_outlined;
      case TipoNotificacao.comentario:
        return Icons.chat_bubble_outline;
      case TipoNotificacao.curtida:
        return Icons.favorite_outline;
      case TipoNotificacao.amizade:
        return Icons.people_alt_outlined;
      case TipoNotificacao.grupo:
        return Icons.groups_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Notificações')),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const ShimmerList();
    }
    if (_error != null) {
      return ErrorRetryState(message: _error!, onRetry: _load);
    }
    if (_notifications.isEmpty) {
      return const EmptyState(
        icon: Icons.notifications_none_rounded,
        message: 'Nenhuma notificação por aqui ainda.',
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
        itemCount: _notifications.length,
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (context, i) {
          final n = _notifications[i];
          final canOpenRecommendation =
              n.tipo == TipoNotificacao.recomendacao && n.referenciaId != null;

          final card = AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeInOut,
            decoration: BoxDecoration(
              color: n.lida ? AppColors.surface : AppColors.accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(16),
              border: n.lida
                  ? null
                  : Border.all(color: AppColors.accent.withValues(alpha: 0.4)),
            ),
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: AppColors.accent.withValues(alpha: 0.2),
                  child: Icon(_iconFor(n.tipo), color: AppColors.accent, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        n.texto,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              fontWeight: n.lida ? FontWeight.normal : FontWeight.w600,
                            ),
                      ),
                      const SizedBox(height: 4),
                      Text(relativeTime(n.geradaEm), style: Theme.of(context).textTheme.bodySmall),
                    ],
                  ),
                ),
                if (!n.lida)
                  Container(
                    width: 8,
                    height: 8,
                    margin: const EdgeInsets.only(top: 4),
                    decoration: const BoxDecoration(
                      color: AppColors.accent,
                      shape: BoxShape.circle,
                    ),
                  ),
              ],
            ),
          );

          return Dismissible(
            key: ValueKey(n.id),
            direction: DismissDirection.endToStart,
            background: Container(
              alignment: Alignment.centerRight,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              margin: const EdgeInsets.only(bottom: 0),
              decoration: BoxDecoration(
                color: AppColors.error,
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(Icons.delete_outline, color: Colors.white),
            ),
            onDismissed: (_) => _delete(n),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: canOpenRecommendation
                  ? () => context.push('/recommendation/${n.referenciaId}').then((_) => _load())
                  : null,
              child: card,
            ),
          );
        },
      ),
    );
  }
}
