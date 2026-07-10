import 'package:dio/dio.dart';

import '../core/api_client.dart';
import '../models/comentario.dart';
import '../models/recomendacao.dart';

/// Resposta de `GET /recommendations`: recebidas (diretas + de grupos) e
/// enviadas.
class RecommendationsFeed {
  const RecommendationsFeed({
    this.recebidas = const [],
    this.enviadas = const [],
  });

  final List<Recomendacao> recebidas;
  final List<Recomendacao> enviadas;

  factory RecommendationsFeed.fromJson(Map<String, dynamic> json) {
    List<Recomendacao> parseList(String key) {
      final raw = json[key] as List?;
      if (raw == null) return const [];
      return raw
          .map((r) => Recomendacao.fromJson(r as Map<String, dynamic>))
          .toList();
    }

    return RecommendationsFeed(
      recebidas: parseList('recebidas'),
      enviadas: parseList('enviadas'),
    );
  }
}

/// `POST/GET /recommendations`, curtir, comentar (RN-005/006/007/009).
class RecommendationsRepository {
  RecommendationsRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<Recomendacao> create({
    required TipoConteudo tipo,
    required int tmdbId,
    required String titulo,
    String? posterUrl,
    double? notaMedia,
    int? toUserId,
    int? toGroupId,
    String? mensagem,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '/recommendations',
        data: {
          'tipo': tipoConteudoToJson(tipo),
          'tmdb_id': tmdbId,
          'titulo': titulo,
          if (posterUrl != null) 'poster_url': posterUrl,
          if (notaMedia != null) 'nota_media': notaMedia,
          if (toUserId != null) 'to_user_id': toUserId,
          if (toGroupId != null) 'to_group_id': toGroupId,
          if (mensagem != null && mensagem.isNotEmpty) 'mensagem': mensagem,
        },
      );
      return Recomendacao.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw toApiException(e);
    }
  }

  Future<RecommendationsFeed> feed() async {
    try {
      final response = await _apiClient.dio.get('/recommendations');
      return RecommendationsFeed.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw toApiException(e);
    }
  }

  /// Busca uma recomendação por id, já com `vistoPor`/`avaliacoes` (também
  /// registra a visualização do usuário atual, como efeito colateral).
  Future<Recomendacao> getById(int id) async {
    try {
      final response = await _apiClient.dio.get('/recommendations/$id');
      return Recomendacao.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw toApiException(e);
    }
  }

  /// Curtir/descurtir (toggle). Retorna `true` se ficou curtido.
  Future<bool> toggleLike(int recommendationId) async {
    try {
      final response =
          await _apiClient.dio.post('/recommendations/$recommendationId/like');
      final data = response.data;
      // O backend responde {curtiu: bool, curtidas_count: int}.
      if (data is Map && data['curtiu'] != null) {
        return data['curtiu'] as bool;
      }
      return true;
    } on DioException catch (e) {
      throw toApiException(e);
    }
  }

  Future<List<Comentario>> comments(int recommendationId) async {
    try {
      final response = await _apiClient.dio
          .get('/recommendations/$recommendationId/comments');
      final data = response.data;
      final list = data is List ? data : (data['results'] as List? ?? []);
      return list
          .map((c) => Comentario.fromJson(c as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw toApiException(e);
    }
  }

  Future<Comentario> addComment({
    required int recommendationId,
    required String texto,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '/recommendations/$recommendationId/comments',
        data: {'texto': texto},
      );
      return Comentario.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw toApiException(e);
    }
  }
}
