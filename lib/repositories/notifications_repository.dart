import 'package:dio/dio.dart';

import '../core/api_client.dart';
import '../models/notificacao.dart';

/// `GET /notifications`, `POST /notifications/read` (RN-011).
class NotificationsRepository {
  NotificationsRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<List<Notificacao>> list() async {
    try {
      final response = await _apiClient.dio.get('/notifications');
      final data = response.data;
      final list = data is List ? data : (data['results'] as List? ?? []);
      return list
          .map((n) => Notificacao.fromJson(n as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw toApiException(e);
    }
  }

  Future<void> markAllRead() async {
    try {
      await _apiClient.dio.post('/notifications/read');
    } on DioException catch (e) {
      throw toApiException(e);
    }
  }

  Future<void> delete(int id) async {
    try {
      await _apiClient.dio.delete('/notifications/$id');
    } on DioException catch (e) {
      throw toApiException(e);
    }
  }
}
