import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../models/item_social.dart';
import '../../../theme/app_theme.dart';
import '../../recommendation/social_widgets.dart';

/// Lista horizontal da home de Explorar mostrando filmes/séries que amigos
/// já assistiram (ou querem assistir), com até 3 avatares de quem aparece
/// em cada pôster (mesmo padrão visual de `GroupRecommendationCard`).
class SocialPosterCarousel extends StatelessWidget {
  const SocialPosterCarousel({super.key, required this.titulo, required this.itens});

  final String titulo;
  final List<ItemSocial> itens;

  static const _maxAvatares = 3;

  @override
  Widget build(BuildContext context) {
    if (itens.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(titulo, style: Theme.of(context).textTheme.titleMedium),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 230,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: itens.length,
            separatorBuilder: (context, index) => const SizedBox(width: 12),
            itemBuilder: (context, index) {
              final item = itens[index];
              return SizedBox(
                width: 130,
                child: _SocialPosterItem(item: item),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _SocialPosterItem extends StatelessWidget {
  const _SocialPosterItem({required this.item});

  final ItemSocial item;

  @override
  Widget build(BuildContext context) {
    final visiveis = item.pessoas.take(SocialPosterCarousel._maxAvatares).toList();
    final extras = item.pessoas.length - visiveis.length;
    final heroTag = 'social-${item.tipo}-${item.tmdbId}';

    return InkWell(
      onTap: () => context.push('/details/${item.tipo}/${item.tmdbId}'),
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
                          errorWidget: (context, url, error) => _fallback(),
                        )
                      : _fallback(),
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
          const SizedBox(height: 4),
          SizedBox(
            height: 24,
            width: 20.0 * ((visiveis.length + (extras > 0 ? 1 : 0) - 1).clamp(0, 999)) + 24,
            child: Stack(
              children: [
                for (var i = 0; i < visiveis.length; i++)
                  Positioned(
                    left: i * 18.0,
                    child: Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.background, width: 2),
                      ),
                      child: UserAvatar(
                        avatarUrl: visiveis[i].avatarUrl,
                        nome: visiveis[i].nome,
                        radius: 11,
                      ),
                    ),
                  ),
                if (extras > 0)
                  Positioned(
                    left: visiveis.length * 18.0,
                    child: CircleAvatar(
                      radius: 11,
                      backgroundColor: AppColors.surface,
                      child: Text(
                        '+$extras',
                        style: const TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _fallback() => Container(
        color: AppColors.surface,
        child: Icon(
          item.tipo == 'serie' ? Icons.tv_outlined : Icons.movie_outlined,
          color: AppColors.textSecondary,
        ),
      );
}
