import 'recomendacao.dart';
import 'usuario.dart';

/// Uma pessoa que recomendou o item no grupo, com o texto que ela escreveu
/// ao recomendar (`mensagem`, opcional — distinto da avaliação de quem já
/// assistiu).
class RecomendadorGrupo {
  const RecomendadorGrupo({required this.usuario, this.mensagem});

  final Usuario usuario;
  final String? mensagem;

  factory RecomendadorGrupo.fromJson(Map<String, dynamic> json) {
    return RecomendadorGrupo(
      usuario: Usuario.fromJson(json),
      mensagem: json['mensagem'] as String?,
    );
  }
}

/// `grupo` de `GET /movie/:id` e `GET /tv/:id` quando chamados com
/// `?grupo_id=`: quem recomendou este item no grupo (com o texto de cada
/// um) e quem já assistiu (com nota + texto da avaliação de cada um).
class GrupoContexto {
  const GrupoContexto({
    this.recomendadoPor = const [],
    this.avaliacoes = const [],
  });

  final List<RecomendadorGrupo> recomendadoPor;
  final List<AvaliacaoInfo> avaliacoes;

  factory GrupoContexto.fromJson(Map<String, dynamic> json) {
    return GrupoContexto(
      recomendadoPor: (json['recomendado_por'] as List? ?? [])
          .map((u) => RecomendadorGrupo.fromJson(u as Map<String, dynamic>))
          .toList(),
      avaliacoes: (json['avaliacoes'] as List? ?? [])
          .map((a) => AvaliacaoInfo.fromJson(a as Map<String, dynamic>))
          .toList(),
    );
  }
}
