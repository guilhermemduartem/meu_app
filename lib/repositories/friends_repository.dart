import 'package:dio/dio.dart';

import '../core/api_client.dart';
import '../models/amizade.dart';
import '../models/usuario.dart';

/// `POST /friends/request`, `POST /friends/accept`, `GET /friends`,
/// `GET /friends/pending` (RN-003).
class FriendsRepository {
  FriendsRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<void> request(int toUserId) async {
    try {
      await _apiClient.dio.post(
        '/friends/request',
        data: {'to_user_id': toUserId},
      );
    } on DioException catch (e) {
      throw toApiException(e);
    }
  }

  Future<void> accept(int fromUserId) async {
    try {
      await _apiClient.dio.post(
        '/friends/accept',
        data: {'from_user_id': fromUserId},
      );
    } on DioException catch (e) {
      throw toApiException(e);
    }
  }

  Future<List<Usuario>> friends() async {
    try {
      final response = await _apiClient.dio.get('/friends');
      final data = response.data;
      final list = data is List ? data : (data['results'] as List? ?? []);
      return list
          .map((u) => Usuario.fromJson(u as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw toApiException(e);
    }
  }

  Future<List<Amizade>> pending() async {
    try {
      final response = await _apiClient.dio.get('/friends/pending');
      final data = response.data;
      final list = data is List ? data : (data['results'] as List? ?? []);
      return list
          .map((a) => Amizade.fromJson(a as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw toApiException(e);
    }
  }

  Future<void> delete(int usuarioId) async {
    try {
      await _apiClient.dio.delete('/friends/$usuarioId');
    } on DioException catch (e) {
      throw toApiException(e);
    }
  }

  Future<void> block(int usuarioId) async {
    try {
      await _apiClient.dio.post('/friends/$usuarioId/block');
    } on DioException catch (e) {
      throw toApiException(e);
    }
  }
}
