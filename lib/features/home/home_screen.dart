import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api_client.dart';
import '../../models/recomendacao.dart';
import '../../providers/auth_provider.dart';
import 'home_providers.dart';
import 'widgets/feed_skeleton.dart';
import 'widgets/feed_state_views.dart';
import 'widgets/notification_bell.dart';
import 'widgets/recommendation_card.dart';

/// Rótulo de agrupamento por recência do feed, calculado a partir de
/// `enviadoEm`. A lista já vem ordenada DESC do backend, então dá pra
/// agrupar em uma única passada.
String _bucketLabel(DateTime enviadoEm) {
  final agora = DateTime.now();
  final hoje = DateTime(agora.year, agora.month, agora.day);
  final dia = DateTime(enviadoEm.year, enviadoEm.month, enviadoEm.day);
  final diferenca = hoje.difference(dia).inDays;
  if (diferenca <= 0) return 'Hoje';
  if (diferenca == 1) return 'Ontem';
  if (diferenca < 7) return 'Esta semana';
  return 'Mais antigas';
}

/// Tela 2 da spec: feed de recomendações RECEBIDAS.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  String _primeiroNome(String? nomeCompleto) {
    final nome = (nomeCompleto ?? '').trim();
    if (nome.isEmpty) return '';
    return nome.split(RegExp(r'\s+')).first;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final usuario = ref.watch(authProvider.select((s) => s.usuario));
    final unreadAsync = ref.watch(unreadNotificationsCountProvider);
    final feedAsync = ref.watch(homeFeedProvider);

    final primeiroNome = _primeiroNome(usuario?.nome);

    return Scaffold(
      appBar: AppBar(
        title: Text(primeiroNome.isEmpty ? 'Olá' : 'Olá, $primeiroNome'),
        actions: [
          NotificationBell(
            unreadCount: unreadAsync.asData?.value ?? 0,
            onTap: () {
              context.push('/notifications').then((_) {
                ref.invalidate(unreadNotificationsCountProvider);
              });
            },
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(unreadNotificationsCountProvider);
          ref.invalidate(homeFeedProvider);
          await ref.read(homeFeedProvider.future);
        },
        child: feedAsync.when(
          loading: () => const FeedSkeletonList(),
          error: (error, stackTrace) => FeedErrorState(
            message: toApiException(error).message,
            onRetry: () => ref.invalidate(homeFeedProvider),
          ),
          data: (recomendacoes) {
            if (recomendacoes.isEmpty) {
              return const FeedEmptyState();
            }

            // Agrupa por recência intercalando rótulos de seção (String) com
            // as recomendações (Recomendacao) em uma única lista linear.
            final linhas = <Object>[];
            String? bucketAtual;
            var cardIndex = 0;
            for (final r in recomendacoes) {
              final bucket = _bucketLabel(r.enviadoEm);
              if (bucket != bucketAtual) {
                linhas.add(bucket);
                bucketAtual = bucket;
              }
              linhas.add(r);
            }

            return ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
              itemCount: linhas.length,
              separatorBuilder: (context, index) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final linha = linhas[index];
                if (linha is String) {
                  return Padding(
                    padding: EdgeInsets.only(top: index == 0 ? 0 : 8, bottom: 4),
                    child: Text(
                      linha,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  );
                }
                final r = linha as Recomendacao;
                final animatedIndex = cardIndex++;
                return _AnimatedFeedItem(
                  index: animatedIndex,
                  child: RecommendationCard(
                    recomendacao: r,
                    onTap: () => context
                        .push('/recommendation/${r.id}')
                        .then((_) => ref.invalidate(homeFeedProvider)),
                    onToggleLike: () {
                      ref
                          .read(homeFeedProvider.notifier)
                          .toggleLike(r.id)
                          .catchError((Object e) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(toApiException(e).message)),
                          );
                        }
                      });
                    },
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

/// Entrada com fade + slide sutil (spec: 100–300ms, easeOutCubic) para os
/// cards do feed.
class _AnimatedFeedItem extends StatefulWidget {
  const _AnimatedFeedItem({required this.index, required this.child});

  final int index;
  final Widget child;

  @override
  State<_AnimatedFeedItem> createState() => _AnimatedFeedItemState();
}

class _AnimatedFeedItemState extends State<_AnimatedFeedItem>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fade;
  late final Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 260),
    );
    _fade = CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic);
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.06),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));

    final delay = Duration(milliseconds: 30 * widget.index.clamp(0, 6));
    Future.delayed(delay, () {
      if (mounted) _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fade,
      child: SlideTransition(position: _slide, child: widget.child),
    );
  }
}
