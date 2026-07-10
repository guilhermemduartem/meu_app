import 'package:dio/dio.dart';

import '../core/api_client.dart';

/// `POST /uploads` — sobe uma imagem (foto de grupo, avatar etc.) e
/// devolve a URL já pronta pra salvar em `imagem_url`/`avatar_url`.
class UploadsRepository {
  UploadsRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<String> uploadImage(String filePath) async {
    try {
      final data = FormData.fromMap({
        'image': await MultipartFile.fromFile(filePath),
      });
      final response = await _apiClient.dio.post('/uploads', data: data);
      return (response.data as Map<String, dynamic>)['url'] as String;
    } on DioException catch (e) {
      throw toApiException(e);
    }
  }
}
