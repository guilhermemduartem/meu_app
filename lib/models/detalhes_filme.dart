import 'elenco.dart';
import 'grupo_contexto.dart';

/// Resposta de `GET /movie/:id`.
class DetalhesFilme {
  const DetalhesFilme({
    required this.tmdbId,
    required this.titulo,
    this.sinopse,
    this.ano,
    this.duracao,
    this.generos = const [],
    this.notaMedia,
    this.posterUrl,
    this.backdropUrl,
    this.elenco = const [],
    this.equipe = const [],
    this.trailerYoutubeKey,
    this.grupo,
  });

  final int tmdbId;
  final String titulo;
  final String? sinopse;
  final int? ano;

  /// Duração em minutos.
  final int? duracao;
  final List<String> generos;
  final double? notaMedia;
  final String? posterUrl;
  final String? backdropUrl;
  final List<Elenco> elenco;
  final List<Elenco> equipe;
  final String? trailerYoutubeKey;
  final GrupoContexto? grupo;

  factory DetalhesFilme.fromJson(Map<String, dynamic> json) {
    return DetalhesFilme(
      tmdbId: (json['tmdb_id'] ?? json['id']) as int,
      titulo: json['titulo'] as String,
      sinopse: json['sinopse'] as String?,
      ano: json['ano'] as int?,
      duracao: json['duracao'] as int?,
      generos: (json['generos'] as List?)?.map((g) => g.toString()).toList() ??
          const [],
      notaMedia: (json['nota_media'] as num?)?.toDouble(),
      posterUrl: json['poster_url'] as String?,
      backdropUrl: json['backdrop_url'] as String?,
      elenco: (json['elenco'] as List?)
              ?.map((e) => Elenco.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
      equipe: (json['equipe'] as List?)
              ?.map((e) => Elenco.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
      trailerYoutubeKey: json['trailer_youtube_key'] as String?,
      grupo: json['grupo'] != null
          ? GrupoContexto.fromJson(json['grupo'] as Map<String, dynamic>)
          : null,
    );
  }
}
