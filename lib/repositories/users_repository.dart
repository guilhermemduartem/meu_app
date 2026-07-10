import 'package:dio/dio.dart';

import '../core/api_client.dart';
import '../models/assistido.dart';
import '../models/usuario.dart';

/// `GET/PUT /users/me`, `GET /users/search`, `GET /users/:id`.
class UsersRepository {
  UsersRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<Usuario> me() async {
    try {
      final response = await _apiClient.dio.get('/users/me');
      return Usuario.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw toApiException(e);
    }
  }

  Future<Usuario> updateMe({
    String? nome,
    String? bio,
    String? avatarUrl,
    String? idioma,
  }) async {
    try {
      final response = await _apiClient.dio.put(
        '/users/me',
        data: {
          'nome': ?nome,
          'bio': ?bio,
          'avatar_url': ?avatarUrl,
          'idioma': ?idioma,
        },
      );
      return Usuario.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw toApiException(e);
    }
  }

  Future<void> deleteMe() async {
    try {
      await _apiClient.dio.delete('/users/me');
    } on DioException catch (e) {
      throw toApiException(e);
    }
  }

  Future<List<Usuario>> search(String query) async {
    try {
      final response = await _apiClient.dio.get(
        '/users/search',
        queryParameters: {'q': query},
      );
      final data = response.data;
      final list = data is List ? data : (data['results'] as List? ?? []);
      return list
          .map((u) => Usuario.fromJson(u as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw toApiException(e);
    }
  }

  Future<Usuario> perfil(int id) async {
    try {
      final response = await _apiClient.dio.get('/users/$id');
      return Usuario.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw toApiException(e);
    }
  }

  Future<List<Assistido>> watchedDe(int id) async {
    try {
      final response = await _apiClient.dio.get('/users/$id/watched');
      final data = response.data as Map<String, dynamic>;
      final results = data['results'] as List? ?? [];
      return results
          .map((a) => Assistido.fromJson(a as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw toApiException(e);
    }
  }
}
