import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../models/grupo_recomendacao_agrupada.dart';
import '../../../theme/app_theme.dart';
import '../../recommendation/social_widgets.dart';

/// Card de recomendação agrupada de um grupo: capa maior + até 3 avatares
/// de quem recomendou o mesmo item (com "+N" pro resto).
class GroupRecommendationCard extends StatelessWidget {
  const GroupRecommendationCard({
    super.key,
    required this.item,
    required this.onTap,
  });

  final GrupoRecomendacaoAgrupada item;
  final VoidCallback onTap;

  static const _maxAvatares = 3;

  @override
  Widget build(BuildContext context) {
    final recomendadores = item.recomendadores;
    final visiveis = recomendadores.take(_maxAvatares).toList();
    final extras = recomendadores.length - visiveis.length;

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  width: 68,
                  height: 96,
                  child: item.posterUrl != null
                      ? CachedNetworkImage(
                          imageUrl: item.posterUrl!,
                          fit: BoxFit.cover,
                          errorWidget: (_, _, _) => _fallback(),
                        )
                      : _fallback(),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.titulo,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 28,
                      width: 20.0 *
                              ((visiveis.length + (extras > 0 ? 1 : 0) - 1)
                                  .clamp(0, 999)) +
                          28,
                      child: Stack(
                        children: [
                          for (var i = 0; i < visiveis.length; i++)
                            Positioned(
                              left: i * 20.0,
                              child: Container(
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(color: AppColors.surface, width: 2),
                                ),
                                child: UserAvatar(
                                  avatarUrl: visiveis[i].avatarUrl,
                                  nome: visiveis[i].nome,
                                  radius: 13,
                                ),
                              ),
                            ),
                          if (extras > 0)
                            Positioned(
                              left: visiveis.length * 20.0,
                              child: CircleAvatar(
                                radius: 13,
                                backgroundColor: AppColors.surface,
                                child: Text(
                                  '+$extras',
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _legenda(),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: AppColors.textSecondary),
            ],
          ),
        ),
      ),
    );
  }

  String _legenda() {
    if (item.recomendadores.isEmpty) return 'Recomendado no grupo';
    final primeiro = item.recomendadores.first.nome;
    final resto = item.recomendadores.length - 1;
    if (resto <= 0) return 'Recomendado por $primeiro';
    return 'Recomendado por $primeiro e mais $resto pessoa${resto > 1 ? 's' : ''}';
  }

  Widget _fallback() => Container(
        color: AppColors.surface,
        child: const Icon(Icons.movie_outlined, color: AppColors.textSecondary),
      );
}
