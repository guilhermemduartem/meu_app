import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../repositories/auth_repository.dart';
import '../repositories/catalog_repository.dart';
import '../repositories/explore_social_repository.dart';
import '../repositories/friends_repository.dart';
import '../repositories/groups_repository.dart';
import '../repositories/nao_assistir_repository.dart';
import '../repositories/notifications_repository.dart';
import '../repositories/recommendations_repository.dart';
import '../repositories/uploads_repository.dart';
import '../repositories/users_repository.dart';
import '../repositories/watched_repository.dart';
import '../repositories/watchlist_repository.dart';
import 'api_providers.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(ref.watch(apiClientProvider));
});

final usersRepositoryProvider = Provider<UsersRepository>((ref) {
  return UsersRepository(ref.watch(apiClientProvider));
});

final friendsRepositoryProvider = Provider<FriendsRepository>((ref) {
  return FriendsRepository(ref.watch(apiClientProvider));
});

final groupsRepositoryProvider = Provider<GroupsRepository>((ref) {
  return GroupsRepository(ref.watch(apiClientProvider));
});

final catalogRepositoryProvider = Provider<CatalogRepository>((ref) {
  return CatalogRepository(ref.watch(apiClientProvider));
});

final recommendationsRepositoryProvider =
    Provider<RecommendationsRepository>((ref) {
  return RecommendationsRepository(ref.watch(apiClientProvider));
});

final watchedRepositoryProvider = Provider<WatchedRepository>((ref) {
  return WatchedRepository(ref.watch(apiClientProvider));
});

final notificationsRepositoryProvider =
    Provider<NotificationsRepository>((ref) {
  return NotificationsRepository(ref.watch(apiClientProvider));
});

final uploadsRepositoryProvider = Provider<UploadsRepository>((ref) {
  return UploadsRepository(ref.watch(apiClientProvider));
});

final watchlistRepositoryProvider = Provider<WatchlistRepository>((ref) {
  return WatchlistRepository(ref.watch(apiClientProvider));
});

final exploreSocialRepositoryProvider = Provider<ExploreSocialRepository>((ref) {
  return ExploreSocialRepository(ref.watch(apiClientProvider));
});

final naoAssistirRepositoryProvider = Provider<NaoAssistirRepository>((ref) {
  return NaoAssistirRepository(ref.watch(apiClientProvider));
});
