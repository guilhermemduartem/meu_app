/// Item de `GET /search/multi?q=`:
/// `{tmdb_id, tipo, titulo, ano, poster_url, nota_media}`.
class ItemBusca {
  const ItemBusca({
    required this.tmdbId,
    required this.tipo,
    required this.titulo,
    this.ano,
    this.posterUrl,
    this.notaMedia,
  });

  final int tmdbId;

  /// `filme` ou `serie` (proxy do TMDB `search/multi` normalizado).
  final String tipo;
  final String titulo;
  final int? ano;
  final String? posterUrl;
  final double? notaMedia;

  factory ItemBusca.fromJson(Map<String, dynamic> json) {
    return ItemBusca(
      tmdbId: json['tmdb_id'] as int,
      tipo: json['tipo'] as String,
      titulo: json['titulo'] as String,
      ano: json['ano'] as int?,
      posterUrl: json['poster_url'] as String?,
      notaMedia: (json['nota_media'] as num?)?.toDouble(),
    );
  }
}
