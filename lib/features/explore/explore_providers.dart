import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/explore_home.dart';
import '../../models/item_social.dart';
import '../../providers/repository_providers.dart';

/// As 3 listas (filmes populares, séries populares, filmes lançamentos)
/// exibidas na tela Explorar antes de o usuário pesquisar.
final exploreHomeProvider = FutureProvider.autoDispose<ExploreHome>((ref) {
  return ref.watch(catalogRepositoryProvider).exploreHome();
});

/// Filmes/séries que os amigos do usuário já assistiram, agregados por
/// item — mostrado como carrossel social no topo da home de Explorar.
final watchedByFriendsProvider = FutureProvider.autoDispose<List<ItemSocial>>((ref) {
  return ref.watch(exploreSocialRepositoryProvider).watchedByFriends();
});

/// Filmes/séries que os amigos do usuário querem assistir ("assistir mais
/// tarde" deles), agregados por item.
final wishlistByFriendsProvider = FutureProvider.autoDispose<List<ItemSocial>>((ref) {
  return ref.watch(exploreSocialRepositoryProvider).wishlistByFriends();
});
