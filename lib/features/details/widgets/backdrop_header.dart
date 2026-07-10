import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../theme/app_theme.dart';
import '../../../widgets/tmdb_rating_badge.dart';

/// Banner backdrop com gradiente para o fundo `#0D0F14` + Hero do pôster,
/// título, ano e nota (spec tela 4).
class BackdropHeader extends StatelessWidget {
  const BackdropHeader({
    super.key,
    required this.heroTag,
    required this.titulo,
    this.backdropUrl,
    this.posterUrl,
    this.ano,
    this.notaMedia,
    this.duracao,
    this.onTapPoster,
  });

  final String heroTag;
  final String titulo;
  final String? backdropUrl;
  final String? posterUrl;
  final int? ano;
  final double? notaMedia;
  final int? duracao;

  /// Toque na capa/pôster — normalmente abre a galeria de capas em tela
  /// cheia. `null` desativa o toque (ex. enquanto a galeria carrega).
  final VoidCallback? onTapPoster;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Stack(
          clipBehavior: Clip.none,
          children: [
            SizedBox(
              height: 300,
              width: double.infinity,
              child: backdropUrl != null
                  ? CachedNetworkImage(imageUrl: backdropUrl!, fit: BoxFit.cover)
                  : Container(color: AppColors.surface),
            ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: const [0.25, 1.0],
                    colors: [
                      Colors.transparent,
                      AppColors.background,
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              top: 4,
              left: 4,
              child: SafeArea(
                bottom: false,
                child: _BackButton(),
              ),
            ),
            Positioned(
              left: 16,
              right: 16,
              bottom: 16,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  GestureDetector(
                    onTap: onTapPoster,
                    child: Hero(
                      tag: heroTag,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: SizedBox(
                          width: 108,
                          height: 162,
                          child: posterUrl != null
                              ? CachedNetworkImage(
                                  imageUrl: posterUrl!,
                                  fit: BoxFit.cover,
                                )
                              : Container(
                                  color: AppColors.surface,
                                  child: const Icon(
                                    Icons.movie_outlined,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            titulo,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 10,
                            children: [
                              if (ano != null)
                                Text(
                                  '$ano',
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                              if (duracao != null)
                                Text(
                                  '${duracao}min',
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                              if (notaMedia != null)
                                TmdbRatingBadge(nota: notaMedia!),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
      ],
    );
  }
}

class _BackButton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black38,
      shape: const CircleBorder(),
      child: IconButton(
        icon: const Icon(Icons.arrow_back, color: Colors.white),
        onPressed: () => Navigator.of(context).maybePop(),
      ),
    );
  }
}
