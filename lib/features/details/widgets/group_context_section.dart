import 'package:flutter/material.dart';

import '../../../models/grupo_contexto.dart';
import '../../../models/recomendacao.dart';
import '../../recommendation/social_widgets.dart';

/// Quem recomendou este item no grupo — nome + o texto que cada um escreveu
/// ao recomendar (se escreveu). Fica no topo da tela de detalhes, acima da
/// sinopse, quando aberta a partir de um card de recomendação de grupo
/// (`?grupo_id=`).
class GroupRecommendersSection extends StatelessWidget {
  const GroupRecommendersSection({super.key, required this.recomendadores});

  final List<RecomendadorGrupo> recomendadores;

  @override
  Widget build(BuildContext context) {
    if (recomendadores.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Recomendado por', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        for (final r in recomendadores)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    UserAvatar(avatarUrl: r.usuario.avatarUrl, nome: r.usuario.nome, radius: 14),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(r.usuario.nome, style: Theme.of(context).textTheme.bodyMedium),
                    ),
                  ],
                ),
                if (r.mensagem != null && r.mensagem!.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Padding(
                    padding: const EdgeInsets.only(left: 38),
                    child: Text(r.mensagem!, style: Theme.of(context).textTheme.bodyMedium),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

/// Avaliações do grupo — nome + nota + texto de quem já assistiu. Fica no
/// final da tela de detalhes, abaixo das temporadas.
class GroupRatingsSection extends StatelessWidget {
  const GroupRatingsSection({super.key, required this.avaliacoes});

  final List<AvaliacaoInfo> avaliacoes;

  @override
  Widget build(BuildContext context) {
    if (avaliacoes.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Avaliações do grupo', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        for (final a in avaliacoes)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    UserAvatar(avatarUrl: a.usuario.avatarUrl, nome: a.usuario.nome, radius: 14),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        a.usuario.nome,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ),
                    RatingStars(nota: a.nota, size: 16),
                  ],
                ),
                if (a.texto != null && a.texto!.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Padding(
                    padding: const EdgeInsets.only(left: 38),
                    child: Text(
                      a.texto!,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}
