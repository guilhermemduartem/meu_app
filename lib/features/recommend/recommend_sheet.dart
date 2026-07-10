import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';
import '../../core/validators.dart';
import '../../models/grupo.dart';
import '../../models/recomendacao.dart';
import '../../models/usuario.dart';
import '../../providers/repository_providers.dart';
import '../../theme/app_theme.dart';
import '../../theme/glass.dart';
import '../recommendation/social_widgets.dart';

enum _Destino { amigo, grupo }

// CONTRATO ESTÁVEL: a tela de detalhes chama esta função com esta
// assinatura exata — não alterar nome nem parâmetros.
/// Abre o bottom sheet de vidro para recomendar um conteúdo a um amigo
/// ou grupo (RN-005).
Future<void> showRecommendSheet(
  BuildContext context, {
  required TipoConteudo tipo,
  required int tmdbId,
  required String titulo,
  String? posterUrl,
  double? notaMedia,
}) {
  return showGlassBottomSheet<void>(
    context: context,
    builder: (context) => _RecommendSheetBody(
      tipo: tipo,
      tmdbId: tmdbId,
      titulo: titulo,
      posterUrl: posterUrl,
      notaMedia: notaMedia,
    ),
  );
}

class _RecommendSheetBody extends ConsumerStatefulWidget {
  const _RecommendSheetBody({
    required this.tipo,
    required this.tmdbId,
    required this.titulo,
    this.posterUrl,
    this.notaMedia,
  });

  final TipoConteudo tipo;
  final int tmdbId;
  final String titulo;
  final String? posterUrl;
  final double? notaMedia;

  @override
  ConsumerState<_RecommendSheetBody> createState() => _RecommendSheetBodyState();
}

class _RecommendSheetBodyState extends ConsumerState<_RecommendSheetBody> {
  _Destino _destino = _Destino.amigo;
  final _mensagemController = TextEditingController();
  int? _selectedFriendId;
  int? _selectedGroupId;
  bool _sending = false;

  late Future<List<Usuario>> _friendsFuture;
  late Future<List<Grupo>> _groupsFuture;

  @override
  void initState() {
    super.initState();
    _friendsFuture = ref.read(friendsRepositoryProvider).friends();
    _groupsFuture = ref.read(groupsRepositoryProvider).list();
  }

  @override
  void dispose() {
    _mensagemController.dispose();
    super.dispose();
  }

  int? get _selectedId =>
      _destino == _Destino.amigo ? _selectedFriendId : _selectedGroupId;

  Future<void> _submit() async {
    final id = _selectedId;
    if (id == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _destino == _Destino.amigo ? 'Escolha um amigo.' : 'Escolha um grupo.',
          ),
        ),
      );
      return;
    }
    final mensagemError = Validators.mensagem(_mensagemController.text);
    if (mensagemError != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(mensagemError)));
      return;
    }

    setState(() => _sending = true);
    try {
      await ref.read(recommendationsRepositoryProvider).create(
            tipo: widget.tipo,
            tmdbId: widget.tmdbId,
            titulo: widget.titulo,
            posterUrl: widget.posterUrl,
            notaMedia: widget.notaMedia,
            toUserId: _destino == _Destino.amigo ? id : null,
            toGroupId: _destino == _Destino.grupo ? id : null,
            mensagem: _mensagemController.text.trim().isEmpty
                ? null
                : _mensagemController.text.trim(),
          );
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Recomendação enviada!')),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _sending = false);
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
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: AppColors.glassBorder,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: SizedBox(
                    width: 48,
                    height: 68,
                    child: widget.posterUrl != null
                        ? CachedNetworkImage(
                            imageUrl: widget.posterUrl!,
                            fit: BoxFit.cover,
                            errorWidget: (_, _, _) => _posterFallback(),
                          )
                        : _posterFallback(),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Recomendar', style: Theme.of(context).textTheme.bodySmall),
                      Text(
                        widget.titulo,
                        style: Theme.of(context).textTheme.titleMedium,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            SegmentedButton<_Destino>(
              segments: const [
                ButtonSegment(
                  value: _Destino.amigo,
                  label: Text('Amigo'),
                  icon: Icon(Icons.person_outline),
                ),
                ButtonSegment(
                  value: _Destino.grupo,
                  label: Text('Grupo'),
                  icon: Icon(Icons.groups_outlined),
                ),
              ],
              selected: {_destino},
              onSelectionChanged: (s) => setState(() => _destino = s.first),
            ),
            const SizedBox(height: 16),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: SizedBox(
                key: ValueKey(_destino),
                height: 220,
                child: _destino == _Destino.amigo
                    ? _buildFriendsList()
                    : _buildGroupsList(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _mensagemController,
              maxLength: 200,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Mensagem (opcional)',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 4),
            ElevatedButton(
              onPressed: _sending ? null : _submit,
              child: _sending
                  ? const SizedBox(
                      height: 22,
                      width: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Enviar'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _posterFallback() => Container(
        color: AppColors.surface,
        child: const Icon(Icons.movie_outlined, color: AppColors.textSecondary),
      );

  Widget _buildFriendsList() {
    return FutureBuilder<List<Usuario>>(
      future: _friendsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return ErrorRetryState(
            message: toApiException(snapshot.error!).message,
            onRetry: () => setState(
              () => _friendsFuture = ref.read(friendsRepositoryProvider).friends(),
            ),
          );
        }
        final friends = snapshot.data ?? [];
        if (friends.isEmpty) {
          return const EmptyState(
            icon: Icons.person_off_outlined,
            message: 'Você ainda não tem amigos para recomendar.',
          );
        }
        return ListView.builder(
          itemCount: friends.length,
          itemBuilder: (context, i) {
            final f = friends[i];
            return _SelectableTile(
              leading: UserAvatar(avatarUrl: f.avatarUrl, nome: f.nome),
              title: f.nome,
              subtitle: f.email,
              selected: _selectedFriendId == f.id,
              onTap: () => setState(() => _selectedFriendId = f.id),
            );
          },
        );
      },
    );
  }

  Widget _buildGroupsList() {
    return FutureBuilder<List<Grupo>>(
      future: _groupsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return ErrorRetryState(
            message: toApiException(snapshot.error!).message,
            onRetry: () => setState(
              () => _groupsFuture = ref.read(groupsRepositoryProvider).list(),
            ),
          );
        }
        final groups = snapshot.data ?? [];
        if (groups.isEmpty) {
          return const EmptyState(
            icon: Icons.groups_outlined,
            message: 'Você ainda não participa de grupos.',
          );
        }
        return ListView.builder(
          itemCount: groups.length,
          itemBuilder: (context, i) {
            final g = groups[i];
            return _SelectableTile(
              leading: const CircleAvatar(
                backgroundColor: AppColors.surface,
                child: Icon(Icons.groups_outlined, color: AppColors.textSecondary),
              ),
              title: g.nome,
              subtitle: g.descricao ?? '',
              selected: _selectedGroupId == g.id,
              onTap: () => setState(() => _selectedGroupId = g.id),
            );
          },
        );
      },
    );
  }
}

class _SelectableTile extends StatelessWidget {
  const _SelectableTile({
    required this.leading,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final Widget leading;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      curve: Curves.easeInOut,
      margin: const EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(
        color: selected ? AppColors.accent.withValues(alpha: 0.15) : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: selected ? AppColors.accent : Colors.transparent,
        ),
      ),
      child: ListTile(
        leading: leading,
        title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: subtitle.isEmpty
            ? null
            : Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis),
        trailing: selected
            ? const Icon(Icons.check_circle, color: AppColors.accent)
            : null,
        onTap: onTap,
      ),
    );
  }
}
