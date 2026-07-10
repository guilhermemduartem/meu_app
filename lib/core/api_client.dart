import 'package:dio/dio.dart';

import 'env.dart';
import 'token_storage.dart';

/// Exceção com mensagem amigável extraída do campo `error` da API
/// (o backend sempre responde erros como `{ "error": "mensagem" }`).
class ApiException implements Exception {
  ApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

/// Cliente HTTP único do app: injeta o token JWT salvo no [TokenStorage] em
/// toda requisição e normaliza erros do backend em [ApiException].
class ApiClient {
  ApiClient({Dio? dio, TokenStorage? tokenStorage})
      : _tokenStorage = tokenStorage ?? TokenStorage(),
        dio = dio ??
            Dio(
              BaseOptions(
                baseUrl: Env.apiBaseUrl,
                connectTimeout: const Duration(seconds: 15),
                receiveTimeout: const Duration(seconds: 15),
                contentType: 'application/json',
              ),
            ) {
    this.dio.interceptors.add(
          InterceptorsWrapper(
            onRequest: (options, handler) async {
              final token = await _tokenStorage.readToken();
              if (token != null && token.isNotEmpty) {
                options.headers['Authorization'] = 'Bearer $token';
              }
              options.headers['X-Idioma'] = idioma;
              handler.next(options);
            },
            onError: (error, handler) {
              handler.next(_normalizeError(error));
            },
          ),
        );
  }

  final Dio dio;
  final TokenStorage _tokenStorage;

  /// Idioma do usuário logado (pt-BR/en-US/es-ES) — mandado em toda
  /// requisição via header `X-Idioma` pro backend repassar ao TMDB.
  /// Atualizado pelo `AuthNotifier` quando o usuário loga ou muda o idioma
  /// na tela de Configurações.
  String idioma = 'pt-BR';

  DioException _normalizeError(DioException error) {
    final response = error.response;
    String message = 'Não foi possível completar a operação. Tente novamente.';

    if (response != null) {
      final data = response.data;
      if (data is Map && data['error'] is String) {
        message = data['error'] as String;
      } else if (error.type == DioExceptionType.badResponse) {
        message = 'Erro inesperado do servidor (${response.statusCode}).';
      }
    } else if (error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.sendTimeout ||
        error.type == DioExceptionType.receiveTimeout) {
      message = 'Tempo de conexão esgotado. Verifique sua internet.';
    } else if (error.type == DioExceptionType.connectionError) {
      message = 'Sem conexão com o servidor.';
    }

    return error.copyWith(
      error: ApiException(message, statusCode: response?.statusCode),
    );
  }
}

/// Extrai uma [ApiException] amigável a partir de qualquer erro lançado por
/// uma chamada via [ApiClient]. Use nos repositórios/telas em blocos catch.
ApiException toApiException(Object error) {
  if (error is ApiException) return error;
  if (error is DioException) {
    final inner = error.error;
    if (inner is ApiException) return inner;
    return ApiException(error.message ?? 'Erro desconhecido.');
  }
  return ApiException(error.toString());
}
