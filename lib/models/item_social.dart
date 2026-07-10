import 'usuario.dart';

/// Item agregado de `GET /explore/watched-by-friends` e
/// `/explore/wishlist-by-friends`: um filme/série + quais amigos já
/// assistiram (ou querem assistir).
class ItemSocial {
  const ItemSocial({
    required this.tipo,
    required this.tmdbId,
    required this.titulo,
    this.posterUrl,
    this.pessoas = const [],
  });

  final String tipo;
  final int tmdbId;
  final String titulo;
  final String? posterUrl;
  final List<Usuario> pessoas;

  factory ItemSocial.fromJson(Map<String, dynamic> json) {
    return ItemSocial(
      tipo: json['tipo'] as String,
      tmdbId: json['tmdb_id'] as int,
      titulo: json['titulo'] as String,
      posterUrl: json['poster_url'] as String?,
      pessoas: (json['pessoas'] as List? ?? [])
          .map((p) => Usuario.fromJson(p as Map<String, dynamic>))
          .toList(),
    );
  }
}
