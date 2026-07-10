import 'package:dio/dio.dart';

import '../core/api_client.dart';
import '../models/usuario.dart';

/// Resultado de login/cadastro: `{token, usuario}`.
class AuthResult {
  const AuthResult({required this.token, required this.usuario});

  final String token;
  final Usuario usuario;

  factory AuthResult.fromJson(Map<String, dynamic> json) {
    return AuthResult(
      token: json['token'] as String,
      usuario: Usuario.fromJson(json['usuario'] as Map<String, dynamic>),
    );
  }
}

/// `POST /auth/register`, `POST /auth/login`.
class AuthRepository {
  AuthRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<AuthResult> register({
    required String nome,
    required String email,
    required String senha,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '/auth/register',
        data: {'nome': nome, 'email': email, 'senha': senha},
      );
      return AuthResult.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw toApiException(e);
    }
  }

  Future<AuthResult> login({
    required String email,
    required String senha,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '/auth/login',
        data: {'email': email, 'senha': senha},
      );
      return AuthResult.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw toApiException(e);
    }
  }
}
