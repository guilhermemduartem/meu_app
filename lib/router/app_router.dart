import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/login_screen.dart';
import '../features/auth/register_screen.dart';
import '../features/community/community_screen.dart';
import '../features/details/details_screen.dart';
import '../features/explore/explore_category_screen.dart';
import '../features/explore/explore_screen.dart';
import '../features/groups/group_detail_screen.dart';
import '../features/home/home_screen.dart';
import '../features/notifications/notifications_screen.dart';
import '../features/person/person_screen.dart';
import '../features/profile/profile_screen.dart';
import '../features/profile/public_profile_screen.dart';
import '../features/recommendation/recommendation_detail_screen.dart';
import '../features/settings/settings_screen.dart';
import '../providers/auth_provider.dart';
import 'app_shell.dart';

final rootNavigatorKey = GlobalKey<NavigatorState>();
final _shellNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'shell');

/// Notifica o [GoRouter] quando o [AuthStatus] muda, para que `redirect`
/// seja reavaliado imediatamente (ex.: logout leva de volta para /login sem
/// esperar uma navegação manual).
class _AuthRefreshNotifier extends ChangeNotifier {
  _AuthRefreshNotifier(this._ref) {
    _subscription = _ref.listen<AuthStatus>(
      authProvider.select((s) => s.status),
      (previous, next) {
        if (previous != next) notifyListeners();
      },
    );
  }

  final Ref _ref;
  late final ProviderSubscription<AuthStatus> _subscription;

  @override
  void dispose() {
    _subscription.close();
    super.dispose();
  }
}

/// Router único do app, com redirecionamento por autenticação (RN-001) e
/// todas as rotas da especificação.
final goRouterProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = _AuthRefreshNotifier(ref);
  ref.onDispose(refreshNotifier.dispose);

  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: '/login',
    debugLogDiagnostics: false,
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      final authState = ref.read(authProvider);
      final loggingIn = state.matchedLocation == '/login' ||
          state.matchedLocation == '/register';

      // Ainda checando token salvo no boot: não redireciona ainda.
      if (authState.status == AuthStatus.checking) return null;

      if (!authState.isAuthenticated && !loggingIn) return '/login';
      if (authState.isAuthenticated && loggingIn) return '/home';
      return null;
    },
    routes: [
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            AppShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            navigatorKey: _shellNavigatorKey,
            routes: [
              GoRoute(path: '/home', builder: (context, state) => const HomeScreen()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/explore', builder: (context, state) => const ExploreScreen()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/groups',
                builder: (context, state) => const CommunityScreen(),
                routes: [
                  GoRoute(
                    path: ':id',
                    builder: (context, state) => GroupDetailScreen(
                      id: int.parse(state.pathParameters['id']!),
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/profile', builder: (context, state) => const ProfileScreen()),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/explore/categoria',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) {
          final args = state.extra as ExploreCategoryArgs;
          return ExploreCategoryScreen(titulo: args.titulo, itens: args.itens);
        },
      ),
      GoRoute(
        path: '/details/:tipo/:id',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => DetailsScreen(
          tipo: state.pathParameters['tipo']!,
          id: int.parse(state.pathParameters['id']!),
          grupoId: int.tryParse(state.uri.queryParameters['grupo_id'] ?? ''),
        ),
      ),
      GoRoute(
        path: '/recommendation/:id',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => RecommendationDetailScreen(
          id: int.parse(state.pathParameters['id']!),
        ),
      ),
      GoRoute(
        path: '/person/:id',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => PersonScreen(
          id: int.parse(state.pathParameters['id']!),
        ),
      ),
      GoRoute(
        path: '/users/:id',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => PublicProfileScreen(
          id: int.parse(state.pathParameters['id']!),
        ),
      ),
      GoRoute(
        path: '/notifications',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const NotificationsScreen(),
      ),
      GoRoute(
        path: '/settings',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const SettingsScreen(),
      ),
    ],
  );
});
