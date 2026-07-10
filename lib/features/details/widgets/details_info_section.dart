import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../details_providers.dart';
import 'cast_list.dart';
import 'genre_chips.dart';
import 'group_context_section.dart';
import 'season_section.dart';

/// Bloco de informações comum às telas de detalhes: quem recomendou (grupo),
/// gêneros, sinopse, elenco, equipe técnica, temporadas e avaliações do
/// grupo. Compartilhado por `DetailsScreen` (tela de Explorar) e
/// `RecommendationDetailScreen`, pra manter as duas telas com o mesmo
/// conteúdo completo do item.
///
/// Ordem (spec do usuário): recomendado-por acima de tudo (inclusive da
/// sinopse) → gêneros → sinopse → elenco → temporadas → avaliações do
/// grupo por último.
class DetailsInfoSection extends StatelessWidget {
  const DetailsInfoSection({super.key, required this.data});

  final DetailsData data;

  @override
  Widget build(BuildContext context) {
    final grupo = data.grupo;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (grupo != null && grupo.recomendadoPor.isNotEmpty) ...[
          GroupRecommendersSection(recomendadores: grupo.recomendadoPor),
          const SizedBox(height: 20),
        ],
        GenreChips(generos: data.generos),
        if (data.generos.isNotEmpty) const SizedBox(height: 20),
        if (data.sinopse != null && data.sinopse!.isNotEmpty) ...[
          Text('Sinopse', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Text(data.sinopse!, style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 20),
        ],
        if (data.elenco.isNotEmpty || data.equipe.isNotEmpty) ...[
          Text('Elenco', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          CastList(
            elenco: [...data.elenco, ...data.equipe],
            onTapPerson: (p) => context.push('/person/${p.id}'),
          ),
          const SizedBox(height: 20),
        ],
        if (data.temporadas.isNotEmpty) ...[
          SeasonSection(tmdbId: data.tmdbId, temporadas: data.temporadas),
          const SizedBox(height: 20),
        ],
        if (grupo != null && grupo.avaliacoes.isNotEmpty)
          GroupRatingsSection(avaliacoes: grupo.avaliacoes),
      ],
    );
  }
}
