import 'dart:math';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api_client.dart';
import '../../core/validators.dart';
import '../../models/grupo.dart';
import '../../models/grupo_recomendacao_agrupada.dart';
import '../../models/mensagem_grupo.dart';
import '../../models/usuario.dart';
import '../../providers/auth_provider.dart';
import '../../providers/repository_providers.dart';
import '../../theme/app_theme.dart';
import '../../theme/glass.dart';
import '../../widgets/fullscreen_image_viewer.dart';
import '../../widgets/group_photo_picker.dart';
import '../recommendation/social_widgets.dart';
import 'widgets/group_recommendation_card.dart';

/// Rota `/groups/:id` — detalhe com membros, recomendações e chat do grupo
/// (RN-004, RN-009).
class GroupDetailScreen extends ConsumerStatefulWidget {
  const GroupDetailScreen({super.key, required this.id});

  final int id;

  @override
  ConsumerState<GroupDetailScreen> createState() => _GroupDetailScreenState();
}

class _GroupDetailScreenState extends ConsumerState<GroupDetailScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  bool _loading = true;
  String? _error;
  Grupo? _grupo;
  List<GrupoRecomendacaoAgrupada> _recomendacoes = const [];
  int? _togglingAdminId;
  int? _removingMemberId;
  String? _backdropPosterUrl;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _load();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final grupo = await ref.read(groupsRepositoryProvider).details(widget.id);
      final recomendacoes =
          await ref.read(groupsRepositoryProvider).recommendations(widget.id);
      if (!mounted) return;
      setState(() {
        _grupo = grupo;
        _recomendacoes = recomendacoes;
        _backdropPosterUrl = _sortearBackdrop(recomendacoes);
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = toApiException(e).message;
      });
    }
  }

  Future<void> _reloadRecommendations() async {
    try {
      final recomendacoes =
          await ref.read(groupsRepositoryProvider).recommendations(widget.id);
      if (!mounted) return;
      setState(() {
        _recomendacoes = recomendacoes;
        _backdropPosterUrl = _sortearBackdrop(recomendacoes);
      });
    } catch (_) {
      // Silencioso — a lista só fica sem atualizar até o próximo pull-to-refresh.
    }
  }

  /// Escolhe (aleatoriamente) o pôster de um dos filmes/séries recomendados
  /// no grupo pra usar de capa atrás da foto do grupo — mesmo efeito da
  /// tela de detalhes, sem precisar buscar um backdrop de verdade no TMDB.
  String? _sortearBackdrop(List<GrupoRecomendacaoAgrupada> recomendacoes) {
    final comPoster = recomendacoes.where((r) => (r.posterUrl ?? '').isNotEmpty).toList();
    if (comPoster.isEmpty) return null;
    return comPoster[Random().nextInt(comPoster.length)].posterUrl;
  }

  Future<void> _openAddFriend() async {
    final grupo = _grupo;
    if (grupo == null) return;
    final added = await showGlassBottomSheet<Usuario>(
      context: context,
      builder: (context) => _AddMemberSheet(
        groupId: grupo.id,
        currentMemberIds: (grupo.membros ?? []).map((m) => m.usuario.id).toSet(),
      ),
    );
    if (added != null) {
      await _load();
      if (!mounted) return;
      showCenterSuccessMessage(
        context,
        richMessage: [
          TextSpan(text: added.nome, style: const TextStyle(fontWeight: FontWeight.bold)),
          const TextSpan(text: ' foi adicionado(a) ao grupo com sucesso.'),
        ],
      );
    }
  }

  Future<void> _openEditGroup() async {
    final grupo = _grupo;
    if (grupo == null) return;
    final updated = await showGlassBottomSheet<Grupo>(
      context: context,
      builder: (context) => _EditGroupSheet(grupo: grupo),
    );
    if (updated != null) {
      _load();
    }
  }

  Future<void> _confirmDelete() async {
    final grupo = _grupo;
    if (grupo == null) return;
    final confirmado = await showConfirmDialog(
      context,
      title: 'Excluir grupo',
      message: 'Tem certeza que deseja excluir "${grupo.nome}"? Essa ação não pode ser desfeita.',
      confirmLabel: 'Excluir',
      destructive: true,
    );
    if (!confirmado) return;

    try {
      await ref.read(groupsRepositoryProvider).delete(grupo.id);
      if (!mounted) return;
      context.pop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(toApiException(e).message)),
      );
    }
  }

  Future<void> _toggleAdmin(MembroGrupo membro) async {
    final grupo = _grupo;
    if (grupo == null) return;

    final tornarAdmin = !membro.admin;
    final confirmado = await showConfirmDialog(
      context,
      title: tornarAdmin ? 'Tornar admin' : 'Remover admin',
      richMessage: [
        TextSpan(text: 'Tem certeza que deseja '),
        TextSpan(text: tornarAdmin ? 'tornar ' : 'remover '),
        TextSpan(
          text: membro.usuario.nome,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        TextSpan(
          text: tornarAdmin
              ? ' administrador(a) do grupo? Ela poderá editar o grupo, remover membros e promover outros admins.'
              : ' de administrador(a) do grupo?',
        ),
      ],
      confirmLabel: tornarAdmin ? 'Tornar admin' : 'Remover',
      destructive: !tornarAdmin,
    );
    if (!confirmado) return;

    setState(() => _togglingAdminId = membro.usuario.id);
    try {
      await ref.read(groupsRepositoryProvider).setAdmin(
            groupId: grupo.id,
            usuarioId: membro.usuario.id,
            admin: !membro.admin,
          );
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(toApiException(e).message)),
      );
    } finally {
      if (mounted) setState(() => _togglingAdminId = null);
    }
  }

  Future<void> _removeMember(MembroGrupo membro) async {
    final grupo = _grupo;
    if (grupo == null) return;

    final confirmado = await showConfirmDialog(
      context,
      title: 'Remover membro',
      richMessage: [
        const TextSpan(text: 'Tem certeza que deseja remover '),
        TextSpan(
          text: membro.usuario.nome,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
        ),
        const TextSpan(
          text: ' do grupo? Ela perde acesso imediatamente e precisa ser '
              'adicionada de novo pra voltar.',
        ),
      ],
      confirmLabel: 'Remover',
      destructive: true,
    );
    if (!confirmado) return;

    setState(() => _removingMemberId = membro.usuario.id);
    try {
      await ref.read(groupsRepositoryProvider).removeMember(
            groupId: grupo.id,
            usuarioId: membro.usuario.id,
          );
      await _load();
      if (!mounted) return;
      showCenterSuccessMessage(
        context,
        richMessage: [
          TextSpan(
            text: membro.usuario.nome,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          const TextSpan(text: ' foi removido(a) do grupo com sucesso.'),
        ],
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(toApiException(e).message)),
      );
    } finally {
      if (mounted) setState(() => _removingMemberId = null);
    }
  }

  Widget _topBackButton() {
    return Positioned(
      top: 4,
      left: 4,
      child: SafeArea(
        bottom: false,
        child: _GroupHeaderIconButton(
          icon: Icons.arrow_back,
          onPressed: () => Navigator.of(context).maybePop(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final grupo = _grupo;
    final meuId = ref.watch(authProvider).usuario?.id;
    final membros = grupo?.membros ?? const <MembroGrupo>[];
    final souAdmin = membros.any((m) => m.usuario.id == meuId && m.admin);

    return Scaffold(
      body: SafeArea(
        top: false,
        bottom: false,
        child: _buildBody(souAdmin, meuId),
      ),
    );
  }

  Widget _buildBody(bool souAdmin, int? meuId) {
    if (_loading) {
      return Stack(children: [const ShimmerList(itemCount: 5), _topBackButton()]);
    }
    if (_error != null) {
      return Stack(children: [ErrorRetryState(message: _error!, onRetry: _load), _topBackButton()]);
    }
    final grupo = _grupo!;
    final membros = grupo.membros ?? const <MembroGrupo>[];

    final avatar = GestureDetector(
      onTap: grupo.imagemUrl != null && grupo.imagemUrl!.isNotEmpty
          ? () => openFullscreenImage(context, grupo.imagemUrl!)
          : null,
      child: GroupAvatar(imagemUrl: grupo.imagemUrl, radius: 56),
    );

    // Nome cabe em 1 linha? Se sim, o cabeçalho pode ser mais baixo (menos
    // vão vazio abaixo do nome) — a foto e o avatar ficam ancorados pelo
    // topo (não pelo rodapé), então não mudam de posição em nenhum caso.
    final larguraNome = MediaQuery.of(context).size.width - 32;
    final precisaDuasLinhas = (TextPainter(
      text: TextSpan(text: grupo.nome, style: Theme.of(context).textTheme.titleLarge),
      maxLines: 1,
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: larguraNome))
        .didExceedMaxLines;
    final alturaCabecalho = precisaDuasLinhas ? 280.0 : 232.0;

    return Column(
      children: [
        SizedBox(
          height: alturaCabecalho,
          width: double.infinity,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              SizedBox(
                height: alturaCabecalho,
                width: double.infinity,
                child: _backdropPosterUrl != null
                    ? Stack(
                        fit: StackFit.expand,
                        children: [
                          CachedNetworkImage(imageUrl: _backdropPosterUrl!, fit: BoxFit.cover),
                          const DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                stops: [0.55, 1.0],
                                colors: [Colors.transparent, AppColors.background],
                              ),
                            ),
                          ),
                        ],
                      )
                    : Container(color: AppColors.surface),
              ),
              _topBackButton(),
              if (souAdmin)
                Positioned(
                  top: 4,
                  right: 4,
                  child: SafeArea(
                    bottom: false,
                    child: Material(
                      color: Colors.black38,
                      shape: const CircleBorder(),
                      child: PopupMenuButton<String>(
                        icon: const Icon(Icons.more_vert, color: Colors.white),
                        onSelected: (value) {
                          if (value == 'edit') _openEditGroup();
                          if (value == 'delete') _confirmDelete();
                        },
                        itemBuilder: (context) => [
                          const PopupMenuItem(value: 'edit', child: Text('Editar grupo')),
                          const PopupMenuItem(
                            value: 'delete',
                            child: Text('Excluir grupo', style: TextStyle(color: AppColors.error)),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              Positioned(
                left: 0,
                right: 0,
                top: 64,
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.background,
                    ),
                    child: avatar,
                  ),
                ),
              ),
              Positioned(
                left: 16,
                right: 16,
                top: 192,
                child: _GroupNameOverlay(nome: grupo.nome),
              ),
            ],
          ),
        ),
        if (grupo.descricao != null && grupo.descricao!.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 2, 16, 0),
            child: Text(
              grupo.descricao!,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        _GroupTabBar(controller: _tabController),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              _RecommendationsTab(
                recomendacoes: _recomendacoes,
                grupoId: grupo.id,
                onRefresh: _load,
                onReturnFromDetails: _reloadRecommendations,
              ),
              _ChatTab(groupId: grupo.id),
              _MembersTab(
                membros: membros,
                souAdmin: souAdmin,
                meuId: meuId,
                togglingAdminId: _togglingAdminId,
                removingMemberId: _removingMemberId,
                onAddFriend: _openAddFriend,
                onToggleAdmin: _toggleAdmin,
                onRemove: _removeMember,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Nome do grupo sobre a capa: até 2 linhas, com "ver nome completo" quando
/// ainda corta — abre o nome inteiro numa caixa responsiva.
class _GroupNameOverlay extends StatelessWidget {
  const _GroupNameOverlay({required this.nome});

  final String nome;

  void _showFullName(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            nome,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.titleLarge;
    return LayoutBuilder(
      builder: (context, constraints) {
        final painter = TextPainter(
          text: TextSpan(text: nome, style: style),
          maxLines: 2,
          textDirection: TextDirection.ltr,
          textAlign: TextAlign.center,
        )..layout(maxWidth: constraints.maxWidth);
        final cortado = painter.didExceedMaxLines;

        return GestureDetector(
          onTap: cortado ? () => _showFullName(context) : null,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                nome,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: style,
              ),
              if (cortado) ...[
                const SizedBox(height: 2),
                Text(
                  'ver nome completo',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.textPrimary.withValues(alpha: 0.75),
                    decoration: TextDecoration.underline,
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

/// Botão circular semi-transparente sobre a capa — mesmo padrão do
/// `_BackButton` do detalhe de filme/série, reaproveitado aqui pra voltar,
/// editar e excluir por cima da imagem (sem `AppBar`).
class _GroupHeaderIconButton extends StatelessWidget {
  const _GroupHeaderIconButton({required this.icon, required this.onPressed});

  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black38,
      shape: const CircleBorder(),
      child: IconButton(
        icon: Icon(icon, color: Colors.white),
        onPressed: onPressed,
      ),
    );
  }
}

/// Barra de abas com larguras proporcionais (não iguais como o `TabBar`
/// padrão) — "Recomendações" fica maior pra caber o nome inteiro sem cortar.
class _GroupTabBar extends StatelessWidget {
  const _GroupTabBar({required this.controller});

  final TabController controller;

  static const _labels = ['Recomendações', 'Chat', 'Membros'];
  static const _flexes = [4, 3, 3];

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        return DecoratedBox(
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: AppColors.glassBorder)),
          ),
          child: Row(
            children: [
              for (var i = 0; i < _labels.length; i++)
                Expanded(
                  flex: _flexes[i],
                  child: InkWell(
                    onTap: () => controller.animateTo(i),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        border: Border(
                          bottom: BorderSide(
                            color: controller.index == i ? AppColors.accent : Colors.transparent,
                            width: 2,
                          ),
                        ),
                      ),
                      child: Text(
                        _labels[i],
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: controller.index == i ? AppColors.accent : AppColors.textSecondary,
                          fontWeight: controller.index == i ? FontWeight.w600 : FontWeight.normal,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _RecommendationsTab extends StatelessWidget {
  const _RecommendationsTab({
    required this.recomendacoes,
    required this.grupoId,
    required this.onRefresh,
    required this.onReturnFromDetails,
  });

  final List<GrupoRecomendacaoAgrupada> recomendacoes;
  final int grupoId;
  final Future<void> Function() onRefresh;
  final Future<void> Function() onReturnFromDetails;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: recomendacoes.isEmpty
          ? ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(vertical: 16),
              children: const [
                EmptyState(
                  icon: Icons.movie_filter_outlined,
                  message: 'Nenhuma recomendação neste grupo ainda.',
                ),
              ],
            )
          : ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
              children: [
                for (final item in recomendacoes)
                  GroupRecommendationCard(
                    item: item,
                    onTap: () => context
                        .push('/details/${item.tipo}/${item.tmdbId}?grupo_id=$grupoId')
                        .then((_) => onReturnFromDetails()),
                  ),
              ],
            ),
    );
  }
}

class _MembersTab extends StatelessWidget {
  const _MembersTab({
    required this.membros,
    required this.souAdmin,
    required this.meuId,
    required this.togglingAdminId,
    required this.removingMemberId,
    required this.onAddFriend,
    required this.onToggleAdmin,
    required this.onRemove,
  });

  final List<MembroGrupo> membros;
  final bool souAdmin;
  final int? meuId;
  final int? togglingAdminId;
  final int? removingMemberId;
  final VoidCallback onAddFriend;
  final void Function(MembroGrupo) onToggleAdmin;
  final void Function(MembroGrupo) onRemove;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Membros (${membros.length})', style: Theme.of(context).textTheme.titleMedium),
            if (souAdmin)
              GestureDetector(
                onTap: onAddFriend,
                child: GlassContainer(
                  borderRadius: BorderRadius.circular(20),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.person_add_alt_1, size: 16, color: AppColors.textPrimary),
                      SizedBox(width: 6),
                      Text('Adicionar amigo', style: TextStyle(fontSize: 12, color: AppColors.textPrimary)),
                    ],
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        for (final m in membros)
          _MemberTile(
            membro: m,
            podeGerenciar: souAdmin && m.usuario.id != meuId,
            alterandoAdmin: togglingAdminId == m.usuario.id,
            removendo: removingMemberId == m.usuario.id,
            onToggleAdmin: () => onToggleAdmin(m),
            onRemove: () => onRemove(m),
          ),
      ],
    );
  }
}

class _ChatTab extends ConsumerStatefulWidget {
  const _ChatTab({required this.groupId});

  final int groupId;

  @override
  ConsumerState<_ChatTab> createState() => _ChatTabState();
}

class _ChatTabState extends ConsumerState<_ChatTab> {
  bool _loading = true;
  String? _error;
  List<MensagemGrupo> _mensagens = const [];
  bool _sending = false;
  final _textController = TextEditingController();
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _textController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final mensagens = await ref.read(groupsRepositoryProvider).chatMessages(widget.groupId);
      if (!mounted) return;
      setState(() {
        _mensagens = mensagens;
        _loading = false;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = toApiException(e).message;
      });
    }
  }

  void _scrollToBottom() {
    if (!_scrollController.hasClients) return;
    _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
  }

  Future<void> _send() async {
    final texto = _textController.text.trim();
    final error = Validators.comentario(texto);
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    setState(() => _sending = true);
    try {
      final mensagem = await ref
          .read(groupsRepositoryProvider)
          .sendChatMessage(groupId: widget.groupId, texto: texto);
      if (!mounted) return;
      _textController.clear();
      FocusScope.of(context).unfocus();
      setState(() {
        _mensagens = [..._mensagens, mensagem];
        _sending = false;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());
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
    if (_loading) {
      return const ShimmerList(itemCount: 4, itemHeight: 56);
    }
    if (_error != null) {
      return ErrorRetryState(message: _error!, onRetry: _load);
    }
    final meuId = ref.watch(authProvider).usuario?.id;
    return Column(
      children: [
        Expanded(
          child: _mensagens.isEmpty
              ? const EmptyState(
                  icon: Icons.chat_bubble_outline,
                  message: 'Nenhuma mensagem ainda.\nComece a conversa!',
                )
              : ListView.separated(
                  controller: _scrollController,
                  padding: const EdgeInsets.all(16),
                  itemCount: _mensagens.length,
                  separatorBuilder: (context, index) => const SizedBox(height: 10),
                  itemBuilder: (context, i) => _ChatMessageTile(
                    mensagem: _mensagens[i],
                    isMe: _mensagens[i].usuario.id == meuId,
                  ),
                ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 84),
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.glassBorder),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _textController,
                      textInputAction: TextInputAction.send,
                      minLines: 1,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        hintText: 'Escreva uma mensagem...',
                        border: InputBorder.none,
                      ),
                      onSubmitted: (_) => _send(),
                    ),
                  ),
                  const SizedBox(width: 4),
                  IconButton(
                    onPressed: _sending ? null : _send,
                    icon: _sending
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.send_rounded, color: AppColors.accent),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ChatMessageTile extends StatelessWidget {
  const _ChatMessageTile({required this.mensagem, required this.isMe});

  final MensagemGrupo mensagem;
  final bool isMe;

  @override
  Widget build(BuildContext context) {
    final bolha = Container(
      constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.72),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: isMe ? AppColors.accent.withValues(alpha: 0.28) : AppColors.surface,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!isMe) ...[
            Text(
              mensagem.usuario.nome,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 2),
          ],
          Text(mensagem.texto, style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 4),
          Text(relativeTime(mensagem.enviadoEm), style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );

    if (isMe) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [Flexible(child: bolha)],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        UserAvatar(avatarUrl: mensagem.usuario.avatarUrl, nome: mensagem.usuario.nome, radius: 14),
        const SizedBox(width: 8),
        Flexible(child: bolha),
      ],
    );
  }
}

class _MemberTile extends StatelessWidget {
  const _MemberTile({
    required this.membro,
    required this.podeGerenciar,
    required this.alterandoAdmin,
    required this.removendo,
    required this.onToggleAdmin,
    required this.onRemove,
  });

  final MembroGrupo membro;
  final bool podeGerenciar;
  final bool alterandoAdmin;
  final bool removendo;
  final VoidCallback onToggleAdmin;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final emAndamento = alterandoAdmin || removendo;
    return InkWell(
      onTap: () => context.push('/users/${membro.usuario.id}'),
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            UserAvatar(avatarUrl: membro.usuario.avatarUrl, nome: membro.usuario.nome, radius: 18),
            const SizedBox(width: 12),
            Expanded(
              child: Text(membro.usuario.nome, style: Theme.of(context).textTheme.bodyMedium),
            ),
            if (membro.admin)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.accent.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Text(
                  'Admin',
                  style: TextStyle(fontSize: 11, color: AppColors.accent, fontWeight: FontWeight.w600),
                ),
              ),
            if (podeGerenciar) ...[
              const SizedBox(width: 4),
              emAndamento
                  ? const SizedBox(
                      width: 32,
                      height: 32,
                      child: Padding(
                        padding: EdgeInsets.all(6),
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    )
                  : PopupMenuButton<String>(
                      icon: const Icon(Icons.more_vert, size: 20, color: AppColors.textSecondary),
                      onSelected: (value) {
                        if (value == 'admin') onToggleAdmin();
                        if (value == 'remove') onRemove();
                      },
                      itemBuilder: (context) => [
                        PopupMenuItem(
                          value: 'admin',
                          child: Text(membro.admin ? 'Remover admin' : 'Tornar admin'),
                        ),
                        const PopupMenuItem(
                          value: 'remove',
                          child: Text('Remover do grupo', style: TextStyle(color: AppColors.error)),
                        ),
                      ],
                    ),
            ],
          ],
        ),
      ),
    );
  }
}

class _EditGroupSheet extends ConsumerStatefulWidget {
  const _EditGroupSheet({required this.grupo});

  final Grupo grupo;

  @override
  ConsumerState<_EditGroupSheet> createState() => _EditGroupSheetState();
}

class _EditGroupSheetState extends ConsumerState<_EditGroupSheet> {
  final _formKey = GlobalKey<FormState>();
  late final _nomeController = TextEditingController(text: widget.grupo.nome);
  late final _descricaoController = TextEditingController(text: widget.grupo.descricao ?? '');
  late final _imagemUrlController = TextEditingController(text: widget.grupo.imagemUrl ?? '');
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
      final grupo = await ref.read(groupsRepositoryProvider).update(
            groupId: widget.grupo.id,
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
              Text('Editar grupo', style: Theme.of(context).textTheme.titleLarge),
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
                    : const Text('Salvar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AddMemberSheet extends ConsumerStatefulWidget {
  const _AddMemberSheet({required this.groupId, required this.currentMemberIds});

  final int groupId;
  final Set<int> currentMemberIds;

  @override
  ConsumerState<_AddMemberSheet> createState() => _AddMemberSheetState();
}

class _AddMemberSheetState extends ConsumerState<_AddMemberSheet> {
  late Future<List<Usuario>> _friendsFuture;
  int? _addingId;

  @override
  void initState() {
    super.initState();
    _friendsFuture = ref.read(friendsRepositoryProvider).friends();
  }

  Future<void> _add(Usuario usuario) async {
    setState(() => _addingId = usuario.id);
    try {
      await ref
          .read(groupsRepositoryProvider)
          .addMember(groupId: widget.groupId, usuarioId: usuario.id);
      if (!mounted) return;
      Navigator.of(context).pop(usuario);
    } catch (e) {
      if (!mounted) return;
      setState(() => _addingId = null);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(toApiException(e).message)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: SizedBox(
        height: 380,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Adicionar amigo ao grupo', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            Expanded(
              child: FutureBuilder<List<Usuario>>(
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
                  final candidatos = (snapshot.data ?? [])
                      .where((u) => !widget.currentMemberIds.contains(u.id))
                      .toList();
                  if (candidatos.isEmpty) {
                    return const EmptyState(
                      icon: Icons.person_off_outlined,
                      message: 'Todos os seus amigos já estão no grupo.',
                    );
                  }
                  return ListView.builder(
                    itemCount: candidatos.length,
                    itemBuilder: (context, i) {
                      final u = candidatos[i];
                      return ListTile(
                        leading: UserAvatar(avatarUrl: u.avatarUrl, nome: u.nome),
                        title: Text(u.nome),
                        subtitle: Text(u.email),
                        trailing: _addingId == u.id
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : IconButton(
                                icon: const Icon(Icons.add_circle_outline, color: AppColors.accent),
                                onPressed: () => _add(u),
                              ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
