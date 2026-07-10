import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../models/recomendacao.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/tmdb_rating_badge.dart';
import '../../recommendation/social_widgets.dart';

/// Vermelho fixo do coração de curtir — sempre essa cor, só o preenchido
/// (curtido) ou contorno (não curtido) muda.
const _heartRed = Color(0xFFE5484D);

/// Altura fixa do card — nenhum conteúdo (mensagem grande, sem nota etc.)
/// pode alterar esse valor; o que sobra de espaço vertical é absorvido
/// pelo texto da mensagem (`Expanded`), empurrando curtir/comentar sempre
/// pro rodapé.
const _cardHeight = 190.0;

/// Card SEM vidro (spec: nunca vidro em cards de pôster/feed) para uma
/// recomendação recebida no feed da Home.
class RecommendationCard extends StatefulWidget {
  const RecommendationCard({
    super.key,
    required this.recomendacao,
    required this.onTap,
    required this.onToggleLike,
  });

  final Recomendacao recomendacao;
  final VoidCallback onTap;
  final VoidCallback onToggleLike;

  @override
  State<RecommendationCard> createState() => _RecommendationCardState();
}

class _RecommendationCardState extends State<RecommendationCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _likeController;
  late final Animation<double> _likeScale;

  @override
  void initState() {
    super.initState();
    _likeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
    );
    _likeScale = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.35), weight: 1),
      TweenSequenceItem(tween: Tween(begin: 1.35, end: 1.0), weight: 1),
    ]).animate(CurvedAnimation(parent: _likeController, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _likeController.dispose();
    super.dispose();
  }

  void _handleLikeTap() {
    _likeController.forward(from: 0);
    widget.onToggleLike();
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.recomendacao;
    final remetenteNome = r.remetente?.nome ?? 'Alguém';
    final noGrupo = r.destino?.tipo == 'grupo' ? r.destino!.nome : null;
    final mensagem = (r.mensagem == null || r.mensagem!.isEmpty) ? '-' : r.mensagem!;

    return SizedBox(
      height: _cardHeight,
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: widget.onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: SizedBox(
                    width: 96,
                    height: double.infinity,
                    child: r.posterUrl != null
                        ? CachedNetworkImage(
                            imageUrl: r.posterUrl!,
                            fit: BoxFit.cover,
                            placeholder: (context, url) => Container(
                              color: AppColors.background,
                            ),
                            errorWidget: (context, url, error) => Container(
                              color: AppColors.background,
                              child: const Icon(
                                Icons.movie_outlined,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          )
                        : Container(
                            color: AppColors.background,
                            child: const Icon(
                              Icons.movie_outlined,
                              color: AppColors.textSecondary,
                            ),
                          ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              r.titulo,
                              style: Theme.of(context).textTheme.titleMedium,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (r.notaMedia != null) ...[
                            const SizedBox(width: 6),
                            TmdbRatingBadge(nota: r.notaMedia!),
                          ],
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          UserAvatar(
                            avatarUrl: r.remetente?.avatarUrl,
                            nome: remetenteNome,
                            radius: 9,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              noGrupo != null ? '$remetenteNome no grupo $noGrupo' : remetenteNome,
                              style: Theme.of(context).textTheme.bodySmall,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Expanded(
                        child: Align(
                          alignment: Alignment.topLeft,
                          child: Text(
                            mensagem,
                            style: Theme.of(context).textTheme.bodyMedium,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          ScaleTransition(
                            scale: _likeScale,
                            child: IconButton(
                              visualDensity: VisualDensity.compact,
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                              onPressed: _handleLikeTap,
                              icon: Icon(
                                r.curtiuEu
                                    ? Icons.favorite
                                    : Icons.favorite_border,
                                color: _heartRed,
                                size: 20,
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${r.curtidasCount}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          const SizedBox(width: 16),
                          const Icon(
                            Icons.mode_comment_outlined,
                            color: AppColors.textSecondary,
                            size: 18,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${r.comentariosCount}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
