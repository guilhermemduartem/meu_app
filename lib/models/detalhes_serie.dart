import 'elenco.dart';
import 'grupo_contexto.dart';

/// Item de `temporadas[]` em `GET /tv/:id`.
class Temporada {
  const Temporada({
    required this.numero,
    required this.nome,
    required this.episodiosTotal,
  });

  final int numero;
  final String nome;
  final int episodiosTotal;

  factory Temporada.fromJson(Map<String, dynamic> json) {
    return Temporada(
      numero: json['numero'] as int,
      nome: json['nome'] as String,
      episodiosTotal: json['episodios_total'] as int,
    );
  }
}

/// Resposta de `GET /tv/:id`: idem a filme + `temporadas[]`.
class DetalhesSerie {
  const DetalhesSerie({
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
    this.temporadas = const [],
    this.grupo,
  });

  final int tmdbId;
  final String titulo;
  final String? sinopse;
  final int? ano;
  final int? duracao;
  final List<String> generos;
  final double? notaMedia;
  final String? posterUrl;
  final String? backdropUrl;
  final List<Elenco> elenco;
  final List<Elenco> equipe;
  final String? trailerYoutubeKey;
  final List<Temporada> temporadas;
  final GrupoContexto? grupo;

  factory DetalhesSerie.fromJson(Map<String, dynamic> json) {
    return DetalhesSerie(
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
      temporadas: (json['temporadas'] as List?)
              ?.map((t) => Temporada.fromJson(t as Map<String, dynamic>))
              .toList() ??
          const [],
      grupo: json['grupo'] != null
          ? GrupoContexto.fromJson(json['grupo'] as Map<String, dynamic>)
          : null,
    );
  }
}
