import 'package:dio/dio.dart';

import '../core/api_client.dart';
import '../models/item_desejado.dart';
import '../models/recomendacao.dart';

/// `POST/DELETE/GET /watchlist` — "Assistir mais tarde".
class WatchlistRepository {
  WatchlistRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<ItemDesejado> add({
    required TipoConteudo tipo,
    required int tmdbId,
    required String titulo,
    String? posterUrl,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '/watchlist',
        data: {
          'tipo': tipoConteudoToJson(tipo),
          'tmdb_id': tmdbId,
          'titulo': titulo,
          if (posterUrl != null) 'poster_url': posterUrl,
        },
      );
      return ItemDesejado.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw toApiException(e);
    }
  }

  Future<void> remove({required TipoConteudo tipo, required int tmdbId}) async {
    try {
      await _apiClient.dio.delete(
        '/watchlist',
        data: {'tipo': tipoConteudoToJson(tipo), 'tmdb_id': tmdbId},
      );
    } on DioException catch (e) {
      throw toApiException(e);
    }
  }

  Future<List<ItemDesejado>> list() async {
    try {
      final response = await _apiClient.dio.get('/watchlist');
      final data = response.data;
      final list = data is List ? data : (data['results'] as List? ?? []);
      return list
          .map((a) => ItemDesejado.fromJson(a as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw toApiException(e);
    }
  }
}
