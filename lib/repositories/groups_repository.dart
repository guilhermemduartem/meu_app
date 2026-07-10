import 'package:dio/dio.dart';

import '../core/api_client.dart';
import '../models/grupo.dart';
import '../models/grupo_recomendacao_agrupada.dart';
import '../models/mensagem_grupo.dart';

/// `POST/GET /groups`, `GET/PUT/DELETE /groups/:id`,
/// `POST /groups/:id/members`, `PUT /groups/:id/members/:usuarioId`,
/// `GET /groups/:id/recommendations`, `GET/POST /groups/:id/chat` (RN-004).
class GroupsRepository {
  GroupsRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<Grupo> create({
    required String nome,
    String? descricao,
    String? imagemUrl,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '/groups',
        data: {'nome': nome, 'descricao': descricao, 'imagem_url': imagemUrl},
      );
      return Grupo.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw toApiException(e);
    }
  }

  Future<Grupo> update({
    required int groupId,
    required String nome,
    String? descricao,
    String? imagemUrl,
  }) async {
    try {
      final response = await _apiClient.dio.put(
        '/groups/$groupId',
        data: {'nome': nome, 'descricao': descricao, 'imagem_url': imagemUrl},
      );
      return Grupo.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw toApiException(e);
    }
  }

  Future<void> delete(int groupId) async {
    try {
      await _apiClient.dio.delete('/groups/$groupId');
    } on DioException catch (e) {
      throw toApiException(e);
    }
  }

  Future<void> setAdmin({
    required int groupId,
    required int usuarioId,
    required bool admin,
  }) async {
    try {
      await _apiClient.dio.put(
        '/groups/$groupId/members/$usuarioId',
        data: {'admin': admin},
      );
    } on DioException catch (e) {
      throw toApiException(e);
    }
  }

  Future<List<GrupoRecomendacaoAgrupada>> recommendations(int groupId) async {
    try {
      final response =
          await _apiClient.dio.get('/groups/$groupId/recommendations');
      final data = response.data as Map<String, dynamic>;
      final results = data['results'] as List? ?? [];
      return results
          .map(
            (r) => GrupoRecomendacaoAgrupada.fromJson(r as Map<String, dynamic>),
          )
          .toList();
    } on DioException catch (e) {
      throw toApiException(e);
    }
  }

  Future<List<Grupo>> list() async {
    try {
      final response = await _apiClient.dio.get('/groups');
      final data = response.data;
      final list = data is List ? data : (data['results'] as List? ?? []);
      return list
          .map((g) => Grupo.fromJson(g as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw toApiException(e);
    }
  }

  Future<Grupo> details(int id) async {
    try {
      final response = await _apiClient.dio.get('/groups/$id');
      return Grupo.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw toApiException(e);
    }
  }

  Future<void> addMember({required int groupId, required int usuarioId}) async {
    try {
      await _apiClient.dio.post(
        '/groups/$groupId/members',
        data: {'usuario_id': usuarioId},
      );
    } on DioException catch (e) {
      throw toApiException(e);
    }
  }

  Future<void> removeMember({required int groupId, required int usuarioId}) async {
    try {
      await _apiClient.dio.delete('/groups/$groupId/members/$usuarioId');
    } on DioException catch (e) {
      throw toApiException(e);
    }
  }

  Future<List<MensagemGrupo>> chatMessages(int groupId) async {
    try {
      final response = await _apiClient.dio.get('/groups/$groupId/chat');
      final data = response.data as Map<String, dynamic>;
      final results = data['results'] as List? ?? [];
      return results
          .map((m) => MensagemGrupo.fromJson(m as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw toApiException(e);
    }
  }

  Future<MensagemGrupo> sendChatMessage({
    required int groupId,
    required String texto,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '/groups/$groupId/chat',
        data: {'texto': texto},
      );
      return MensagemGrupo.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw toApiException(e);
    }
  }
}
