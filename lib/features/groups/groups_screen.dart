import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api_client.dart';
import '../../core/validators.dart';
import '../../models/grupo.dart';
import '../../providers/repository_providers.dart';
import '../../theme/app_theme.dart';
import '../../theme/glass.dart';
import '../../widgets/group_photo_picker.dart';
import '../recommendation/social_widgets.dart';

/// Aba "Grupos" da tela Comunidade — lista dos grupos do usuário logado
/// (RN-004), com criação de grupo em bottom sheet de vidro. Sem `AppBar`
/// própria: é embutida como uma das abas de `CommunityScreen`.
class GroupsScreen extends ConsumerStatefulWidget {
  const GroupsScreen({super.key});

  @override
  ConsumerState<GroupsScreen> createState() => _GroupsScreenState();
}

class _GroupsScreenState extends ConsumerState<GroupsScreen> {
  late Future<List<Grupo>> _groupsFuture;

  @override
  void initState() {
    super.initState();
    _groupsFuture = ref.read(groupsRepositoryProvider).list();
  }

  void _reload() {
    setState(() => _groupsFuture = ref.read(groupsRepositoryProvider).list());
  }

  Future<void> _openCreateGroup() async {
    final created = await showGlassBottomSheet<Grupo>(
      context: context,
      builder: (context) => const _CreateGroupSheet(),
    );
    if (created != null) {
      _reload();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Grupo "${created.nome}" criado!')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: FutureBuilder<List<Grupo>>(
        future: _groupsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const ShimmerList();
          }
          if (snapshot.hasError) {
            return ErrorRetryState(
              message: toApiException(snapshot.error!).message,
              onRetry: _reload,
            );
          }
          final groups = snapshot.data ?? [];
          if (groups.isEmpty) {
            return EmptyState(
              icon: Icons.groups_outlined,
              message: 'Você ainda não participa de nenhum grupo.\nCrie um para recomendar aos seus amigos!',
              action: ElevatedButton.icon(
                onPressed: _openCreateGroup,
                icon: const Icon(Icons.add),
                label: const Text('Criar grupo'),
              ),
            );
          }
          return RefreshIndicator(
            onRefresh: () async {
              _reload();
              await _groupsFuture;
            },
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
              itemCount: groups.length,
              itemBuilder: (context, i) {
                final g = groups[i];
                return _GroupCard(
                  grupo: g,
                  onTap: () => context.push('/groups/${g.id}').then((_) => _reload()),
                );
              },
            ),
          );
        },
      ),
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 84),
        child: _GlassCreateGroupFab(onTap: _openCreateGroup),
      ),
    );
  }
}

class _GroupCard extends StatelessWidget {
  const _GroupCard({required this.grupo, required this.onTap});

  final Grupo grupo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              GroupAvatar(imagemUrl: grupo.imagemUrl, radius: 24),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(grupo.nome, style: Theme.of(context).textTheme.titleMedium),
                    if (grupo.descricao != null && grupo.descricao!.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        grupo.descricao!,
                        style: Theme.of(context).textTheme.bodySmall,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: AppColors.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}

class _GlassCreateGroupFab extends StatelessWidget {
  const _GlassCreateGroupFab({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: GlassContainer(
        borderRadius: BorderRadius.circular(28),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.add, color: AppColors.textPrimary),
            SizedBox(width: 8),
            Text('Criar grupo', style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}

class _CreateGroupSheet extends ConsumerStatefulWidget {
  const _CreateGroupSheet();

  @override
  ConsumerState<_CreateGroupSheet> createState() => _CreateGroupSheetState();
}

class _CreateGroupSheetState extends ConsumerState<_CreateGroupSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nomeController = TextEditingController();
  final _descricaoController = TextEditingController();
  final _imagemUrlController = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _nomeController.dispose();
    _descricaoController.dispose();
    _imagemUrlController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final grupo = await ref.read(groupsRepositoryProvider).create(
            nome: _nomeController.text.trim(),
            descricao: _descricaoController.text.trim().isEmpty
                ? null
                : _descricaoController.text.trim(),
            imagemUrl: _imagemUrlController.text.trim().isEmpty
                ? null
                : _imagemUrlController.text.trim(),
          );
      if (!mounted) return;
      Navigator.of(context).pop(grupo);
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
              Text('Criar grupo', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 16),
              TextFormField(
                controller: _nomeController,
                autofocus: true,
                maxLength: 35,
                decoration: const InputDecoration(labelText: 'Nome do grupo'),
                validator: Validators.nomeGrupo,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _descricaoController,
                maxLines: 3,
                decoration: const InputDecoration(labelText: 'Descrição (opcional)'),
              ),
              const SizedBox(height: 12),
              GroupPhotoPicker(controller: _imagemUrlController),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _saving ? null : _submit,
                child: _saving
                    ? const SizedBox(
                        height: 22,
                        width: 22,
                        child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white),
                      )
                    : const Text('Criar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
