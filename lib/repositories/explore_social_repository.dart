import 'package:dio/dio.dart';

import '../core/api_client.dart';
import '../models/item_social.dart';

/// `GET /explore/watched-by-friends`, `GET /explore/wishlist-by-friends`.
class ExploreSocialRepository {
  ExploreSocialRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<List<ItemSocial>> watchedByFriends() => _fetch('/explore/watched-by-friends');

  Future<List<ItemSocial>> wishlistByFriends() => _fetch('/explore/wishlist-by-friends');

  Future<List<ItemSocial>> _fetch(String path) async {
    try {
      final response = await _apiClient.dio.get(path);
      final data = response.data as Map<String, dynamic>;
      final results = data['results'] as List? ?? [];
      return results
          .map((r) => ItemSocial.fromJson(r as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw toApiException(e);
    }
  }
}
