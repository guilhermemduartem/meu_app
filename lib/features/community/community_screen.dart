import 'package:flutter/material.dart';

import '../friends/friends_screen.dart';
import '../groups/groups_screen.dart';
import '../recommendation/social_widgets.dart';

/// Tela da aba "Comunidade" do menu inferior: separa Grupos, Amigos e
/// Encontros em abas — cada uma é a tela que já existia (`GroupsScreen`,
/// `FriendsScreen`), só que embutidas aqui em vez de terem cada uma sua
/// própria `AppBar`.
class CommunityScreen extends StatelessWidget {
  const CommunityScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Comunidade'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Grupos'),
              Tab(text: 'Amigos'),
              Tab(text: 'Encontros'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            GroupsScreen(),
            FriendsScreen(),
            _EncontrosTab(),
          ],
        ),
      ),
    );
  }
}

/// Placeholder — combinar encontros pra assistir filme com os amigos.
class _EncontrosTab extends StatelessWidget {
  const _EncontrosTab();

  @override
  Widget build(BuildContext context) {
    return const EmptyState(
      icon: Icons.event_available_outlined,
      message: 'Em breve: combine encontros pra assistir filme com os amigos.',
    );
  }
}
