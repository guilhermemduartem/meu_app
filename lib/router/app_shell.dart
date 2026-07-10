import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../providers/tab_provider.dart';
import '../theme/glass.dart';

/// Shell de navegação por abas (Início, Explorar, Grupos, Perfil) com a
/// [GlassBottomNavBar] flutuante. Publica a aba ativa em
/// [activeTabIndexProvider] pra cada tela recarregar seus dados quando
/// volta a ficar visível (o `IndexedStack` do go_router mantém as abas
/// vivas ao trocar, então sem isso os dados ficam parados).
class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  static const _items = [
    GlassNavItem(icon: Icons.home_outlined, activeIcon: Icons.home, label: 'Início'),
    GlassNavItem(icon: Icons.explore_outlined, activeIcon: Icons.explore, label: 'Explorar'),
    GlassNavItem(icon: Icons.groups_outlined, activeIcon: Icons.groups, label: 'Comunidade'),
    GlassNavItem(icon: Icons.person_outline, activeIcon: Icons.person, label: 'Perfil'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(activeTabIndexProvider.notifier).set(navigationShell.currentIndex);
    });

    return Scaffold(
      extendBody: true,
      body: navigationShell,
      bottomNavigationBar: GlassBottomNavBar(
        currentIndex: navigationShell.currentIndex,
        items: _items,
        onTap: (index) => navigationShell.goBranch(
          index,
          initialLocation: index == navigationShell.currentIndex,
        ),
      ),
    );
  }
}
