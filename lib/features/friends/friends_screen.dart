import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api_client.dart';
import '../../models/amizade.dart';
import '../../models/usuario.dart';
import '../../providers/repository_providers.dart';
import '../../theme/app_theme.dart';
import '../recommendation/social_widgets.dart';

/// Aba "Amigos" da tela Comunidade: lista de amigos, convites pendentes e
/// busca de usuários (RN-003). Sem `AppBar` própria: é embutida como uma
/// das abas de `CommunityScreen`. Estado das abas Amigos/Convites fica
/// aqui (e não em cada aba) pra aceitar um convite atualizar as duas na
/// hora, sem precisar sair e voltar pra tela.
class FriendsScreen extends ConsumerStatefulWidget {
  const FriendsScreen({super.key});

  @override
  ConsumerState<FriendsScreen> createState() => _FriendsScreenState();
}

class _FriendsScreenState extends ConsumerState<FriendsScreen> {
  late Future<List<Usuario>> _friendsFuture;
  late Future<List<Amizade>> _pendingFuture;

  @override
  void initState() {
    super.initState();
    _friendsFuture = ref.read(friendsRepositoryProvider).friends();
    _pendingFuture = ref.read(friendsRepositoryProvider).pending();
  }

  Future<void> _reloadFriends() async {
    final future = ref.read(friendsRepositoryProvider).friends();
    setState(() => _friendsFuture = future);
    await future;
  }

  Future<void> _reloadPending() async {
    final future = ref.read(friendsRepositoryProvider).pending();
    setState(() => _pendingFuture = future);
    await future;
  }

  /// Aceita o convite e recarrega as duas abas (a de convites, que perde o
  /// item, e a de amigos, que ganha o novo amigo).
  Future<void> _acceptInvite(Amizade convite) async {
    await ref.read(friendsRepositoryProvider).accept(convite.usuario1Id);
    await Future.wait([_reloadPending(), _reloadFriends()]);
  }

  Future<void> _removeFriend(Usuario amigo) async {
    final confirmado = await showConfirmDialog(
      context,
      title: 'Excluir amizade',
      richMessage: [
        const TextSpan(text: 'Tem certeza que deseja excluir '),
        TextSpan(text: amigo.nome, style: const TextStyle(fontWeight: FontWeight.bold)),
        const TextSpan(text: ' da sua lista de amigos?'),
      ],
      confirmLabel: 'Excluir',
      destructive: true,
    );
    if (!confirmado) return;
    await ref.read(friendsRepositoryProvider).delete(amigo.id);
    await _reloadFriends();
  }

  Future<void> _blockFriend(Usuario amigo) async {
    final confirmado = await showConfirmDialog(
      context,
      title: 'Bloquear',
      richMessage: [
        const TextSpan(text: 'Tem certeza que deseja bloquear '),
        TextSpan(text: amigo.nome, style: const TextStyle(fontWeight: FontWeight.bold)),
        const TextSpan(text: '? Vocês deixam de ser amigos e ela não poderá te enviar convites.'),
      ],
      confirmLabel: 'Bloquear',
      destructive: true,
    );
    if (!confirmado) return;
    await ref.read(friendsRepositoryProvider).block(amigo.id);
    await _reloadFriends();
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Column(
        children: [
          Material(
            color: Theme.of(context).scaffoldBackgroundColor,
            child: const TabBar(
              tabs: [
                Tab(text: 'Amigos'),
                Tab(text: 'Convites'),
                Tab(text: 'Buscar'),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              children: [
                _FriendsTab(
                  future: _friendsFuture,
                  onReload: _reloadFriends,
                  onRemove: _removeFriend,
                  onBlock: _blockFriend,
                ),
                _PendingTab(
                  future: _pendingFuture,
                  onReload: _reloadPending,
                  onAccept: _acceptInvite,
                ),
                const _SearchTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FriendsTab extends StatefulWidget {
  const _FriendsTab({
    required this.future,
    required this.onReload,
    required this.onRemove,
    required this.onBlock,
  });

  final Future<List<Usuario>> future;
  final Future<void> Function() onReload;
  final Future<void> Function(Usuario) onRemove;
  final Future<void> Function(Usuario) onBlock;

  @override
  State<_FriendsTab> createState() => _FriendsTabState();
}

class _FriendsTabState extends State<_FriendsTab> {
  int? _actingOnId;

  Future<void> _handle(Usuario amigo, Future<void> Function(Usuario) action) async {
    setState(() => _actingOnId = amigo.id);
    try {
      await action(amigo);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(toApiException(e).message)),
      );
    } finally {
      if (mounted) setState(() => _actingOnId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Usuario>>(
      future: widget.future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const ShimmerList();
        }
        if (snapshot.hasError) {
          return ErrorRetryState(
            message: toApiException(snapshot.error!).message,
            onRetry: widget.onReload,
          );
        }
        final friends = snapshot.data ?? [];
        if (friends.isEmpty) {
          return EmptyState(
            icon: Icons.person_off_outlined,
            message: 'Você ainda não tem amigos.\nUse a aba "Buscar" para encontrar pessoas.',
          );
        }
        return RefreshIndicator(
          onRefresh: widget.onReload,
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
            itemCount: friends.length,
            itemBuilder: (context, i) {
              final f = friends[i];
              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  onTap: () => context.push('/users/${f.id}'),
                  leading: UserAvatar(avatarUrl: f.avatarUrl, nome: f.nome),
                  title: Text(f.nome),
                  subtitle: Text(f.email),
                  trailing: _actingOnId == f.id
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : PopupMenuButton<String>(
                          icon: const Icon(Icons.more_vert, color: AppColors.textSecondary),
                          onSelected: (value) {
                            if (value == 'block') _handle(f, widget.onBlock);
                            if (value == 'remove') _handle(f, widget.onRemove);
                          },
                          itemBuilder: (context) => const [
                            PopupMenuItem(value: 'block', child: Text('Bloquear')),
                            PopupMenuItem(
                              value: 'remove',
                              child: Text('Excluir amizade', style: TextStyle(color: AppColors.error)),
                            ),
                          ],
                        ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}

class _PendingTab extends StatefulWidget {
  const _PendingTab({
    required this.future,
    required this.onReload,
    required this.onAccept,
  });

  final Future<List<Amizade>> future;
  final Future<void> Function() onReload;
  final Future<void> Function(Amizade) onAccept;

  @override
  State<_PendingTab> createState() => _PendingTabState();
}

class _PendingTabState extends State<_PendingTab> {
  int? _acceptingId;

  Future<void> _accept(Amizade convite) async {
    setState(() => _acceptingId = convite.id);
    try {
      await widget.onAccept(convite);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Você e ${convite.usuario?.nome ?? 'esse usuário'} agora são amigos!')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(toApiException(e).message)),
      );
    } finally {
      if (mounted) setState(() => _acceptingId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Amizade>>(
      future: widget.future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const ShimmerList();
        }
        if (snapshot.hasError) {
          return ErrorRetryState(
            message: toApiException(snapshot.error!).message,
            onRetry: widget.onReload,
          );
        }
        final pendentes = snapshot.data ?? [];
        if (pendentes.isEmpty) {
          return const EmptyState(
            icon: Icons.mail_outline,
            message: 'Nenhum convite de amizade pendente.',
          );
        }
        return RefreshIndicator(
          onRefresh: widget.onReload,
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
            itemCount: pendentes.length,
            itemBuilder: (context, i) {
              final convite = pendentes[i];
              final nome = convite.usuario?.nome ?? 'Usuário';
              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  leading: UserAvatar(avatarUrl: convite.usuario?.avatarUrl, nome: nome),
                  title: Text(nome),
                  subtitle: Text(convite.usuario?.email ?? ''),
                  trailing: _acceptingId == convite.id
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : FilledButton(
                          onPressed: () => _accept(convite),
                          child: const Text('Aceitar'),
                        ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}

class _SearchTab extends ConsumerStatefulWidget {
  const _SearchTab();

  @override
  ConsumerState<_SearchTab> createState() => _SearchTabState();
}

class _SearchTabState extends ConsumerState<_SearchTab>
    with AutomaticKeepAliveClientMixin {
  final _controller = TextEditingController();
  Timer? _debounce;
  Future<List<Usuario>>? _resultsFuture;
  final Set<int> _invited = {};

  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    _controller.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    final query = value.trim();
    if (query.length < 2) {
      setState(() => _resultsFuture = null);
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 400), () {
      setState(() {
        _resultsFuture = ref.read(usersRepositoryProvider).search(query);
      });
    });
  }

  Future<void> _invite(Usuario usuario) async {
    try {
      await ref.read(friendsRepositoryProvider).request(usuario.id);
      if (!mounted) return;
      setState(() => _invited.add(usuario.id));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Convite enviado para ${usuario.nome}!')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(toApiException(e).message)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: TextField(
            controller: _controller,
            onChanged: _onChanged,
            decoration: const InputDecoration(
              hintText: 'Buscar por nome ou e-mail',
              prefixIcon: Icon(Icons.search),
            ),
          ),
        ),
        Expanded(child: _buildResults()),
      ],
    );
  }

  Widget _buildResults() {
    if (_resultsFuture == null) {
      return const EmptyState(
        icon: Icons.search,
        message: 'Digite ao menos 2 caracteres para buscar pessoas.',
      );
    }
    return FutureBuilder<List<Usuario>>(
      future: _resultsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const ShimmerList();
        }
        if (snapshot.hasError) {
          return ErrorRetryState(
            message: toApiException(snapshot.error!).message,
            onRetry: () => _onChanged(_controller.text),
          );
        }
        final results = snapshot.data ?? [];
        if (results.isEmpty) {
          return const EmptyState(
            icon: Icons.person_search_outlined,
            message: 'Nenhum usuário encontrado.',
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
          itemCount: results.length,
          itemBuilder: (context, i) {
            final u = results[i];
            final invited = _invited.contains(u.id);
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                leading: UserAvatar(avatarUrl: u.avatarUrl, nome: u.nome),
                title: Text(u.nome),
                subtitle: Text(u.email),
                trailing: invited
                    ? const Icon(Icons.check_circle, color: AppColors.accent)
                    : OutlinedButton(
                        onPressed: () => _invite(u),
                        child: const Text('Convidar'),
                      ),
              ),
            );
          },
        );
      },
    );
  }
}
