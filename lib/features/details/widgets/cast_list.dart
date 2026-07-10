import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../models/elenco.dart';
import '../../../theme/app_theme.dart';

/// Elenco (ou equipe técnica) em lista horizontal: foto + nome + personagem
/// (ou cargo). Toca em uma pessoa com `id` conhecido para abrir seu perfil,
/// se [onTapPerson] for informado.
class CastList extends StatelessWidget {
  const CastList({super.key, required this.elenco, this.onTapPerson});

  final List<Elenco> elenco;
  final ValueChanged<Elenco>? onTapPerson;

  @override
  Widget build(BuildContext context) {
    if (elenco.isEmpty) return const SizedBox.shrink();
    return SizedBox(
      height: 148,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: elenco.length,
        separatorBuilder: (context, index) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          final ator = elenco[index];
          final podeNavegar = onTapPerson != null && ator.id != null;
          return SizedBox(
            width: 90,
            child: InkWell(
              onTap: podeNavegar ? () => onTapPerson!(ator) : null,
              borderRadius: BorderRadius.circular(12),
              child: Column(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(45),
                    child: SizedBox(
                      width: 72,
                      height: 72,
                      child: ator.fotoUrl != null
                          ? CachedNetworkImage(
                              imageUrl: ator.fotoUrl!,
                              fit: BoxFit.cover,
                            )
                          : Container(
                              color: AppColors.surface,
                              child: const Icon(
                                Icons.person_outline,
                                color: AppColors.textSecondary,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    ator.nome,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                  if (ator.personagem != null)
                    Text(
                      ator.personagem!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
