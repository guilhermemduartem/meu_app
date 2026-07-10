import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../models/item_busca.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/tmdb_rating_badge.dart';

/// Item do grid de resultados da busca: pôster (sem vidro) + título + ano.
class PosterGridItem extends StatelessWidget {
  const PosterGridItem({super.key, required this.item, required this.onTap});

  final ItemBusca item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final heroTag = '${item.tipo}-${item.tmdbId}';
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Hero(
              tag: heroTag,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: AspectRatio(
                  aspectRatio: 2 / 3,
                  child: item.posterUrl != null
                      ? CachedNetworkImage(
                          imageUrl: item.posterUrl!,
                          fit: BoxFit.cover,
                          placeholder: (context, url) =>
                              Container(color: AppColors.surface),
                          errorWidget: (context, url, error) => Container(
                            color: AppColors.surface,
                            child: const Icon(
                              Icons.broken_image_outlined,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        )
                      : Container(
                          color: AppColors.surface,
                          child: Icon(
                            item.tipo == 'serie'
                                ? Icons.tv_outlined
                                : Icons.movie_outlined,
                            color: AppColors.textSecondary,
                          ),
                        ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            item.titulo,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          if (item.ano != null || item.notaMedia != null) ...[
            const SizedBox(height: 4),
            Row(
              children: [
                if (item.ano != null)
                  Text(
                    '${item.ano}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                const Spacer(),
                if (item.notaMedia != null)
                  TmdbRatingBadge(nota: item.notaMedia!),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
