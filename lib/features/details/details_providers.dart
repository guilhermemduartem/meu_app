import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/assistido.dart';
import '../../models/detalhes_serie.dart';
import '../../models/elenco.dart';
import '../../models/grupo_contexto.dart';
import '../../models/recomendacao.dart';
import '../../providers/repository_providers.dart';
import '../../repositories/watched_repository.dart';

/// Dados de exibição comuns a filme e série (unifica `DetalhesFilme` e
/// `DetalhesSerie` para a tela de detalhes).
class DetailsData {
  const DetailsData({
    required this.tipo,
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

  final TipoConteudo tipo;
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
}

/// Busca detalhes de filme ou série a partir do `tipo` da rota
/// (`/details/:tipo/:id`). `grupoId`, quando informado (veio de um card de
/// recomendação de grupo), traz `grupo` (quem recomendou + avaliações) na
/// resposta.
final detailsProvider = FutureProvider.autoDispose
    .family<DetailsData, (String tipo, int id, int? grupoId)>((ref, args) async {
  final repo = ref.watch(catalogRepositoryProvider);
  final (tipo, id, grupoId) = args;
  if (tipo == 'serie') {
    final serie = await repo.tv(id, grupoId: grupoId);
    return DetailsData(
      tipo: TipoConteudo.serie,
      tmdbId: serie.tmdbId,
      titulo: serie.titulo,
      sinopse: serie.sinopse,
      ano: serie.ano,
      duracao: serie.duracao,
      generos: serie.generos,
      notaMedia: serie.notaMedia,
      posterUrl: serie.posterUrl,
      backdropUrl: serie.backdropUrl,
      elenco: serie.elenco,
      equipe: serie.equipe,
      trailerYoutubeKey: serie.trailerYoutubeKey,
      temporadas: serie.temporadas,
      grupo: serie.grupo,
    );
  }
  final filme = await repo.movie(id, grupoId: grupoId);
  return DetailsData(
    tipo: TipoConteudo.filme,
    tmdbId: filme.tmdbId,
    titulo: filme.titulo,
    sinopse: filme.sinopse,
    ano: filme.ano,
    duracao: filme.duracao,
    generos: filme.generos,
    notaMedia: filme.notaMedia,
    posterUrl: filme.posterUrl,
    backdropUrl: filme.backdropUrl,
    elenco: filme.elenco,
    equipe: filme.equipe,
    trailerYoutubeKey: filme.trailerYoutubeKey,
    grupo: filme.grupo,
  );
});

/// Lista de "assistidos" do usuário, com métodos para marcar/desmarcar
/// (RN-010) usados pelo botão "Assistido" da tela de detalhes.
class WatchedNotifier extends AsyncNotifier<List<Assistido>> {
  late WatchedRepository _repo;

  @override
  Future<List<Assistido>> build() async {
    _repo = ref.watch(watchedRepositoryProvider);
    return _repo.list();
  }

  Assistido? entryFor(TipoConteudo tipo, int tmdbId) {
    final list = state.value ?? const <Assistido>[];
    for (final a in list) {
      if (a.tipo == tipo && a.tmdbId == tmdbId) return a;
    }
    return null;
  }

  bool isWatched(TipoConteudo tipo, int tmdbId) =>
      entryFor(tipo, tmdbId) != null;

  Future<void> markWatched({
    required TipoConteudo tipo,
    required int tmdbId,
    required String titulo,
    String? posterUrl,
    int? nota,
    String? avaliacaoTexto,
  }) async {
    final assistido = await _repo.upsert(
      tipo: tipo,
      tmdbId: tmdbId,
      titulo: titulo,
      posterUrl: posterUrl,
      nota: nota,
      avaliacaoTexto: avaliacaoTexto,
    );
    final list = <Assistido>[...(state.value ?? const <Assistido>[])]
      ..removeWhere((a) => a.tipo == tipo && a.tmdbId == tmdbId)
      ..add(assistido);
    state = AsyncData(list);
  }

  Future<void> unmarkWatched({
    required TipoConteudo tipo,
    required int tmdbId,
  }) async {
    await _repo.remove(tipo: tipo, tmdbId: tmdbId);
    final list = <Assistido>[...(state.value ?? const <Assistido>[])]
      ..removeWhere((a) => a.tipo == tipo && a.tmdbId == tmdbId);
    state = AsyncData(list);
  }
}

final watchedProvider = AsyncNotifierProvider<WatchedNotifier, List<Assistido>>(
  WatchedNotifier.new,
);
