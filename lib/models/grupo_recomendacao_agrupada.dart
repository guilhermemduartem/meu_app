import 'usuario.dart';

/// Item de `GET /groups/:id/recommendations`: uma recomendação de grupo
/// agregada por `(tipo, tmdb_id)` — quando mais de uma pessoa recomenda o
/// mesmo item no grupo, vira um único card com todos os recomendadores.
class GrupoRecomendacaoAgrupada {
  const GrupoRecomendacaoAgrupada({
    required this.tipo,
    required this.tmdbId,
    required this.titulo,
    this.posterUrl,
    this.mensagem,
    required this.enviadoEm,
    required this.recomendadores,
  });

  /// `filme` ou `serie`.
  final String tipo;
  final int tmdbId;
  final String titulo;
  final String? posterUrl;
  final String? mensagem;
  final DateTime enviadoEm;

  /// Quem recomendou este item no grupo, mais recente primeiro.
  final List<Usuario> recomendadores;

  factory GrupoRecomendacaoAgrupada.fromJson(Map<String, dynamic> json) {
    return GrupoRecomendacaoAgrupada(
      tipo: json['tipo'] as String,
      tmdbId: json['tmdb_id'] as int,
      titulo: json['titulo'] as String,
      posterUrl: json['poster_url'] as String?,
      mensagem: json['mensagem'] as String?,
      enviadoEm: DateTime.parse(json['enviado_em'] as String),
      recomendadores: (json['recomendadores'] as List? ?? [])
          .map((r) => Usuario.fromJson(r as Map<String, dynamic>))
          .toList(),
    );
  }
}
