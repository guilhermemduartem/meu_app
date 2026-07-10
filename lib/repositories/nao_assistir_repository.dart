import 'package:dio/dio.dart';

import '../core/api_client.dart';
import '../models/item_nao_assistir.dart';
import '../models/recomendacao.dart';

/// `POST/DELETE/GET /nao-assistir` — "Não vou assistir": nunca tem nota,
/// só o motivo.
class NaoAssistirRepository {
  NaoAssistirRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<ItemNaoAssistir> add({
    required TipoConteudo tipo,
    required int tmdbId,
    required String titulo,
    String? posterUrl,
    required String motivo,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '/nao-assistir',
        data: {
          'tipo': tipoConteudoToJson(tipo),
          'tmdb_id': tmdbId,
          'titulo': titulo,
          if (posterUrl != null) 'poster_url': posterUrl,
          'motivo': motivo,
        },
      );
      return ItemNaoAssistir.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw toApiException(e);
    }
  }

  Future<void> remove({required TipoConteudo tipo, required int tmdbId}) async {
    try {
      await _apiClient.dio.delete(
        '/nao-assistir',
        data: {'tipo': tipoConteudoToJson(tipo), 'tmdb_id': tmdbId},
      );
    } on DioException catch (e) {
      throw toApiException(e);
    }
  }

  Future<List<ItemNaoAssistir>> list() async {
    try {
      final response = await _apiClient.dio.get('/nao-assistir');
      final data = response.data;
      final list = data is List ? data : (data['results'] as List? ?? []);
      return list
          .map((a) => ItemNaoAssistir.fromJson(a as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw toApiException(e);
    }
  }
}
