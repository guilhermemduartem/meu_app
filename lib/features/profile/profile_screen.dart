import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api_client.dart';
import '../../core/validators.dart';
import '../../models/assistido.dart';
import '../../models/item_desejado.dart';
import '../../models/recomendacao.dart';
import '../../models/usuario.dart';
import '../../providers/auth_provider.dart';
import '../../providers/repository_providers.dart';
import '../../providers/tab_provider.dart';
import '../../repositories/recommendations_repository.dart';
import '../../theme/app_theme.dart';
import '../../theme/glass.dart';
import '../../widgets/group_photo_picker.dart';
import '../recommendation/social_widgets.dart';

/// Tela 9 — Perfil: cabeçalho editável, abas Assistidos/Recomendadas/Assistir
/// mais tarde e logout.
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  late Future<List<Assistido>> _watchedFuture;
  late Future<RecommendationsFeed> _feedFuture;
  late Future<List<ItemDesejado>> _watchlistFuture;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _watchedFuture = ref.read(watchedRepositoryProvider).list();
    _feedFuture = ref.read(recommendationsRepositoryProvider).feed();
    _watchlistFuture = ref.read(watchlistRepositoryProvider).list();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  /// Recarrega as três abas juntas — usada tanto no retry de erro quanto ao
  /// voltar de uma tela que pode ter mudado "assistido"/"recomendadas"/
  /// "assistir mais tarde", e ao a aba Perfil do menu inferior voltar a
  /// ficar ativa.
  void _reloadAll() {
    setState(() {
      _watchedFuture = ref.read(watchedRepositoryProvider).list();
      _feedFuture = ref.read(recommendationsRepositoryProvider).feed();
      _watchlistFuture = ref.read(watchlistRepositoryProvider).list();
    });
  }

  Future<void> _openEditProfile(Usuario usuario) async {
    await showGlassBottomSheet<void>(
      context: context,
      builder: (context) => _EditProfileSheet(usuario: usuario),
    );
  }

  @override
  Widget build(BuildContext context) {
    final usuario = ref.watch(authProvider).usuario;

    // Perfil é a aba de índice 3 do shell — recarrega tudo sempre que ela
    // volta a ficar ativa (o IndexedStack do go_router mantém esta tela
    // viva ao trocar de aba, então sem isso os dados ficam parados).
    ref.listen<int>(activeTabIndexProvider, (previous, next) {
      if (next == 3 && previous != 3) _reloadAll();
    });

    return Scaffold(
      appBar: AppBar(
        title: const Text('Perfil'),
        actions: [
          IconButton(
            tooltip: 'Configurações',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.push('/settings'),
          ),
          IconButton(
            tooltip: 'Sair',
            icon: const Icon(Icons.logout),
            onPressed: () => ref.read(authProvider.notifier).logout(),
          ),
        ],
      ),
      body: usuario == null
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      UserAvatar(avatarUrl: usuario.avatarUrl, nome: usuario.nome, radius: 36),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(usuario.nome, style: Theme.of(context).textTheme.titleLarge),
                            const SizedBox(height: 4),
                            if (usuario.bio != null && usuario.bio!.isNotEmpty)
                              Text(usuario.bio!, style: Theme.of(context).textTheme.bodyMedium)
                            else
                              Text(
                                'Nenhuma bio ainda.',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Editar perfil',
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: () => _openEditProfile(usuario),
                      ),
                    ],
                  ),
                ),
                TabBar(
                  controller: _tabController,
                  isScrollable: true,
                  tabAlignment: TabAlignment.start,
                  tabs: const [
                    Tab(text: 'Assistidos'),
                    Tab(text: 'Recomendadas'),
                    Tab(text: 'Assistir mais tarde'),
                  ],
                ),
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      _WatchedTab(future: _watchedFuture, onRetry: _reloadAll),
                      _SentTab(future: _feedFuture, onRetry: _reloadAll),
                      _WatchlistTab(future: _watchlistFuture, onRetry: _reloadAll),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}

class _WatchedTab extends StatelessWidget {
  const _WatchedTab({required this.future, required this.onRetry});

  final Future<List<Assistido>> future;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Assistido>>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const ShimmerGrid();
        }
        if (snapshot.hasError) {
          return ErrorRetryState(
            message: toApiException(snapshot.error!).message,
            onRetry: onRetry,
          );
        }
        final assistidos = snapshot.data ?? [];
        if (assistidos.isEmpty) {
          return const EmptyState(
            icon: Icons.visibility_off_outlined,
            message: 'Você ainda não marcou nada como assistido.',
          );
        }
        return GridView.builder(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 0.6,
          ),
          itemCount: assistidos.length,
          itemBuilder: (context, i) {
            final a = assistidos[i];
            return GestureDetector(
              onTap: () => context
                  .push('/details/${a.tipo.name}/${a.tmdbId}')
                  .then((_) => onRetry()),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: a.posterUrl != null
                          ? CachedNetworkImage(
                              imageUrl: a.posterUrl!,
                              fit: BoxFit.cover,
                              width: double.infinity,
                              errorWidget: (_, _, _) => _posterFallback(),
                            )
                          : _posterFallback(),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    a.titulo,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  RatingStars(nota: a.nota, size: 12),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _posterFallback() => Container(
        color: AppColors.surface,
        child: const Icon(Icons.movie_outlined, color: AppColors.textSecondary),
      );
}

class _WatchlistTab extends StatelessWidget {
  const _WatchlistTab({required this.future, required this.onRetry});

  final Future<List<ItemDesejado>> future;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<ItemDesejado>>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const ShimmerGrid();
        }
        if (snapshot.hasError) {
          return ErrorRetryState(
            message: toApiException(snapshot.error!).message,
            onRetry: onRetry,
          );
        }
        final itens = snapshot.data ?? [];
        if (itens.isEmpty) {
          return const EmptyState(
            icon: Icons.bookmark_border_rounded,
            message: 'Nada salvo pra assistir mais tarde ainda.',
          );
        }
        return GridView.builder(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 0.58,
          ),
          itemCount: itens.length,
          itemBuilder: (context, i) {
            final item = itens[i];
            return GestureDetector(
              onTap: () => context
                  .push('/details/${item.tipo.name}/${item.tmdbId}')
                  .then((_) => onRetry()),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: item.posterUrl != null
                          ? CachedNetworkImage(
                              imageUrl: item.posterUrl!,
                              fit: BoxFit.cover,
                              width: double.infinity,
                              errorWidget: (_, _, _) => _posterFallback(),
                            )
                          : _posterFallback(),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.titulo,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _posterFallback() => Container(
        color: AppColors.surface,
        child: const Icon(Icons.movie_outlined, color: AppColors.textSecondary),
      );
}

class _SentTab extends StatelessWidget {
  const _SentTab({required this.future, required this.onRetry});

  final Future<RecommendationsFeed> future;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<RecommendationsFeed>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const ShimmerList();
        }
        if (snapshot.hasError) {
          return ErrorRetryState(
            message: toApiException(snapshot.error!).message,
            onRetry: onRetry,
          );
        }
        final enviadas = snapshot.data?.enviadas ?? const <Recomendacao>[];
        if (enviadas.isEmpty) {
          return const EmptyState(
            icon: Icons.send_outlined,
            message: 'Você ainda não recomendou nada.',
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
          itemCount: enviadas.length,
          itemBuilder: (context, i) {
            final r = enviadas[i];
            final destino = r.destino;
            final subtitle = destino == null
                ? ''
                : (destino.tipo == 'grupo' ? 'Para o grupo ${destino.nome}' : 'Para ${destino.nome}');
            final card = RecommendationCompactCard(
              recomendacao: r,
              subtitle: subtitle,
              onTap: () => context
                  .push('/recommendation/${r.id}')
                  .then((_) => onRetry()),
            );
            if (!r.assistidoPeloDestino) return card;
            return Stack(
              children: [
                Opacity(opacity: 0.55, child: card),
                Positioned(
                  top: 14,
                  right: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.check_circle, size: 12, color: AppColors.accent),
                        SizedBox(width: 4),
                        Text(
                          'Assistido',
                          style: TextStyle(fontSize: 11, color: AppColors.accent, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

class _EditProfileSheet extends ConsumerStatefulWidget {
  const _EditProfileSheet({required this.usuario});

  final Usuario usuario;

  @override
  ConsumerState<_EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends ConsumerState<_EditProfileSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nomeController;
  late final TextEditingController _bioController;
  late final TextEditingController _avatarController;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _nomeController = TextEditingController(text: widget.usuario.nome);
    _bioController = TextEditingController(text: widget.usuario.bio ?? '');
    _avatarController = TextEditingController(text: widget.usuario.avatarUrl ?? '');
  }

  @override
  void dispose() {
    _nomeController.dispose();
    _bioController.dispose();
    _avatarController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final atualizado = await ref.read(usersRepositoryProvider).updateMe(
            nome: _nomeController.text.trim(),
            bio: _bioController.text.trim(),
            avatarUrl: _avatarController.text.trim().isEmpty
                ? null
                : _avatarController.text.trim(),
          );
      ref.read(authProvider.notifier).updateUsuario(atualizado);
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Perfil atualizado!')),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(toApiException(e).message)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Editar perfil', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 16),
              TextFormField(
                controller: _nomeController,
                decoration: const InputDecoration(labelText: 'Nome'),
                validator: Validators.nome,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _bioController,
                maxLines: 3,
                maxLength: 300,
                decoration: const InputDecoration(labelText: 'Bio (opcional)'),
              ),
              const SizedBox(height: 12),
              GroupPhotoPicker(controller: _avatarController),
              const SizedBox(height: 8),
              ElevatedButton(
                onPressed: _saving ? null : _submit,
                child: _saving
                    ? const SizedBox(
                        height: 22,
                        width: 22,
                        child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white),
                      )
                    : const Text('Salvar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
