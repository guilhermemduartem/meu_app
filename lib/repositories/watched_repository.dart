import 'package:dio/dio.dart';

import '../core/api_client.dart';
import '../models/assistido.dart';
import '../models/recomendacao.dart';

/// `POST/DELETE/GET /watched` (RN-010).
class WatchedRepository {
  WatchedRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<Assistido> upsert({
    required TipoConteudo tipo,
    required int tmdbId,
    required String titulo,
    String? posterUrl,
    int? nota,
    String? avaliacaoTexto,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '/watched',
        data: {
          'tipo': tipoConteudoToJson(tipo),
          'tmdb_id': tmdbId,
          'titulo': titulo,
          if (posterUrl != null) 'poster_url': posterUrl,
          if (nota != null) 'nota': nota,
          if (avaliacaoTexto != null) 'avaliacao_texto': avaliacaoTexto,
        },
      );
      return Assistido.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw toApiException(e);
    }
  }

  Future<void> remove({required TipoConteudo tipo, required int tmdbId}) async {
    try {
      await _apiClient.dio.delete(
        '/watched',
        data: {'tipo': tipoConteudoToJson(tipo), 'tmdb_id': tmdbId},
      );
    } on DioException catch (e) {
      throw toApiException(e);
    }
  }

  Future<List<Assistido>> list() async {
    try {
      final response = await _apiClient.dio.get('/watched');
      final data = response.data;
      final list = data is List ? data : (data['results'] as List? ?? []);
      return list
          .map((a) => Assistido.fromJson(a as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw toApiException(e);
    }
  }
}
