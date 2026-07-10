import 'recomendacao.dart';

/// Representa a tabela `assistidos`.
class Assistido {
  const Assistido({
    this.id,
    required this.tipo,
    required this.tmdbId,
    required this.titulo,
    this.posterUrl,
    this.nota,
    this.avaliacaoTexto,
    required this.assistidoEm,
  });

  final int? id;
  final TipoConteudo tipo;
  final int tmdbId;
  final String titulo;
  final String? posterUrl;

  /// 1–5, opcional.
  final int? nota;

  /// Texto da avaliação (distinto de comentário), opcional.
  final String? avaliacaoTexto;
  final DateTime assistidoEm;

  factory Assistido.fromJson(Map<String, dynamic> json) {
    return Assistido(
      id: json['id'] as int?,
      tipo: tipoConteudoFromJson(json['tipo'] as String),
      tmdbId: json['tmdb_id'] as int,
      titulo: json['titulo'] as String,
      posterUrl: json['poster_url'] as String?,
      nota: json['nota'] as int?,
      avaliacaoTexto: json['avaliacao_texto'] as String?,
      assistidoEm: DateTime.parse(json['assistido_em'] as String),
    );
  }

  Map<String, dynamic> toJson() => {
        'tipo': tipoConteudoToJson(tipo),
        'tmdb_id': tmdbId,
        'titulo': titulo,
        'poster_url': posterUrl,
        'nota': nota,
        'avaliacao_texto': avaliacaoTexto,
      };
}
