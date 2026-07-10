import 'package:dio/dio.dart';

import '../core/api_client.dart';
import '../models/detalhes_filme.dart';
import '../models/detalhes_serie.dart';
import '../models/episodio.dart';
import '../models/explore_home.dart';
import '../models/item_busca.dart';
import '../models/pessoa.dart';

/// Proxy do catálogo TMDB via backend: `GET /search/multi`,
/// `GET /discover/home`, `GET /movie/:id`, `GET /tv/:id`,
/// `GET /tv/:id/season/:n`, `GET /person/:id`.
class CatalogRepository {
  CatalogRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<ExploreHome> exploreHome() async {
    try {
      final response = await _apiClient.dio.get('/discover/home');
      return ExploreHome.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw toApiException(e);
    }
  }

  Future<List<ItemBusca>> searchMulti(String query) async {
    try {
      final response = await _apiClient.dio.get(
        '/search/multi',
        queryParameters: {'q': query},
      );
      final data = response.data as Map<String, dynamic>;
      final results = data['results'] as List? ?? [];
      return results
          .map((r) => ItemBusca.fromJson(r as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw toApiException(e);
    }
  }

  Future<DetalhesFilme> movie(int tmdbId, {int? grupoId}) async {
    try {
      final response = await _apiClient.dio.get(
        '/movie/$tmdbId',
        queryParameters: grupoId != null ? {'grupo_id': grupoId} : null,
      );
      return DetalhesFilme.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw toApiException(e);
    }
  }

  Future<DetalhesSerie> tv(int tmdbId, {int? grupoId}) async {
    try {
      final response = await _apiClient.dio.get(
        '/tv/$tmdbId',
        queryParameters: grupoId != null ? {'grupo_id': grupoId} : null,
      );
      return DetalhesSerie.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw toApiException(e);
    }
  }

  Future<List<Episodio>> season({
    required int tmdbId,
    required int numeroTemporada,
  }) async {
    try {
      final response =
          await _apiClient.dio.get('/tv/$tmdbId/season/$numeroTemporada');
      final data = response.data;
      final list = data is List ? data : (data['episodios'] as List? ?? []);
      return list
          .map((e) => Episodio.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw toApiException(e);
    }
  }

  Future<PessoaDetalhes> person(int tmdbId) async {
    try {
      final response = await _apiClient.dio.get('/person/$tmdbId');
      return PessoaDetalhes.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw toApiException(e);
    }
  }

  /// Galeria de capas (backdrops + pôsteres) do filme/série, no idioma
  /// configurado — usada pro visualizador em tela cheia paginar outras
  /// capas além da principal.
  Future<({List<String> backdrops, List<String> posters})> mediaImages({
    required String tipo,
    required int tmdbId,
  }) async {
    try {
      final path = tipo == 'serie' ? '/tv/$tmdbId/images' : '/movie/$tmdbId/images';
      final response = await _apiClient.dio.get(path);
      final data = response.data as Map<String, dynamic>;
      return (
        backdrops: (data['backdrops'] as List? ?? []).cast<String>(),
        posters: (data['posters'] as List? ?? []).cast<String>(),
      );
    } on DioException catch (e) {
      throw toApiException(e);
    }
  }
}
