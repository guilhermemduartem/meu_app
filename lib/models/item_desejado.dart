import 'recomendacao.dart';

/// Representa a tabela `lista_assistir_depois` — "Assistir mais tarde".
class ItemDesejado {
  const ItemDesejado({
    this.id,
    required this.tipo,
    required this.tmdbId,
    required this.titulo,
    this.posterUrl,
    required this.criadoEm,
  });

  final int? id;
  final TipoConteudo tipo;
  final int tmdbId;
  final String titulo;
  final String? posterUrl;
  final DateTime criadoEm;

  factory ItemDesejado.fromJson(Map<String, dynamic> json) {
    return ItemDesejado(
      id: json['id'] as int?,
      tipo: tipoConteudoFromJson(json['tipo'] as String),
      tmdbId: json['tmdb_id'] as int,
      titulo: json['titulo'] as String,
      posterUrl: json['poster_url'] as String?,
      criadoEm: DateTime.parse(json['criado_em'] as String),
    );
  }
}
