import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'features/home/home_providers.dart';
import 'router/app_router.dart';
import 'theme/app_theme.dart';

/// Widget raiz do app: `MaterialApp.router` com tema escuro e localização
/// pt-BR, conforme a especificação.
class MeuApp extends ConsumerWidget {
  const MeuApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(goRouterProvider);
    // Mantém o poller de notificações locais vivo pela vida inteira do app.
    ref.watch(notificationPollerProvider);

    return MaterialApp.router(
      title: 'Recomenda',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.dark,
      locale: const Locale('pt', 'BR'),
      supportedLocales: const [Locale('pt', 'BR')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      routerConfig: router,
    );
  }
}
