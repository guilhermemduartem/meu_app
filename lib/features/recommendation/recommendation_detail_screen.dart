import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';
import '../../core/validators.dart';
import '../../features/details/details_providers.dart';
import '../../features/details/widgets/action_buttons.dart';
import '../../features/details/widgets/backdrop_header.dart';
import '../../features/details/widgets/details_info_section.dart';
import '../../features/details/widgets/details_state_views.dart';
import '../../features/details/widgets/group_context_section.dart';
import '../../features/details/widgets/rating_dialog.dart';
import '../../features/details/widgets/trailer_player.dart';
import '../../models/comentario.dart';
import '../../models/recomendacao.dart';
import '../../providers/repository_providers.dart';
import '../../theme/app_theme.dart';
import '../../widgets/fullscreen_image_viewer.dart';
import '../recommend/recommend_sheet.dart';
import 'social_widgets.dart';

/// Rota `/recommendation/:id` — detalhe completo da recomendação, com
/// conteúdo TMDB + comentários + ações sociais.
class RecommendationDetailScreen extends ConsumerStatefulWidget {
  const RecommendationDetailScreen({super.key, required this.id});

  final int id;

  @override
  ConsumerState<RecommendationDetailScreen> createState() =>
      _RecommendationDetailScreenState();
}

class _RecommendationDetailScreenState
    extends ConsumerState<RecommendationDetailScreen> {
  bool _loading = true;
  String? _error;
  Recomendacao? _item;
  DetailsData? _details;
  List<Comentario> _comments = const [];
  bool _liking = false;
  bool _sendingComment = false;
  bool _markingWatched = false;
  bool _watchlistActionInFlight = false;
  bool _skipActionInFlight = false;
  bool _loadingGallery = false;
  final _commentController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final recommendationsRepo = ref.read(recommendationsRepositoryProvider);
      final found = await recommendationsRepo.getById(widget.id);

      final detailsRepo = ref.read(catalogRepositoryProvider);
      DetailsData details;
      if (found.tipo == TipoConteudo.serie) {
        final serie = await detailsRepo.tv(found.tmdbId);
        details = DetailsData(
          tipo: TipoConteudo.serie,
          tmdbId: serie.tmdbId,
          titulo: serie.titulo,
          sinopse: serie.sinopse,
          ano: serie.ano,
          duracao: serie.duracao,
          generos: serie.generos,
          notaMedia: serie.notaMedia,
          posterUrl: serie.posterUrl,
          backdropUrl: serie.backdropUrl,
          elenco: serie.elenco,
          equipe: serie.equipe,
          trailerYoutubeKey: serie.trailerYoutubeKey,
          temporadas: serie.temporadas,
        );
      } else {
        final filme = await detailsRepo.movie(found.tmdbId);
        details = DetailsData(
          tipo: TipoConteudo.filme,
          tmdbId: filme.tmdbId,
          titulo: filme.titulo,
          sinopse: filme.sinopse,
          ano: filme.ano,
          duracao: filme.duracao,
          generos: filme.generos,
          notaMedia: filme.notaMedia,
          posterUrl: filme.posterUrl,
          backdropUrl: filme.backdropUrl,
          elenco: filme.elenco,
          equipe: filme.equipe,
          trailerYoutubeKey: filme.trailerYoutubeKey,
        );
      }

      final comments = await recommendationsRepo.comments(widget.id);
      if (!mounted) return;
      setState(() {
        _item = found;
        _details = details;
        _comments = comments;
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

  Future<void> _toggleLike() async {
    final item = _item;
    if (item == null || _liking) return;
    final wasLiked = item.curtiuEu;
    setState(() {
      _liking = true;
      _item = item.copyWith(
        curtiuEu: !wasLiked,
        curtidasCount: wasLiked ? item.curtidasCount - 1 : item.curtidasCount + 1,
      );
    });
    try {
      final liked =
          await ref.read(recommendationsRepositoryProvider).toggleLike(widget.id);
      if (!mounted) return;
      if (liked != !wasLiked) {
        setState(() {
          _item = _item!.copyWith(
            curtiuEu: liked,
            curtidasCount:
                item.curtidasCount + (liked ? 1 : 0) - (wasLiked ? 1 : 0),
          );
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _item = item);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(toApiException(e).message)),
      );
    } finally {
      if (mounted) setState(() => _liking = false);
    }
  }

  Future<void> _markAsWatched() async {
    final item = _item;
    final details = _details;
    if (item == null || details == null || _markingWatched) return;

    final alreadyWatched =
        ref.read(watchedProvider.notifier).isWatched(details.tipo, details.tmdbId);

    if (alreadyWatched) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Esse item já está marcado como assistido.')),
      );
      return;
    }

    final result = await showRatingDialog(context);
    if (!mounted || result == null) return;

    setState(() => _markingWatched = true);
    try {
      final recommendationsRepo = ref.read(recommendationsRepositoryProvider);
      await ref.read(watchedProvider.notifier).markWatched(
            tipo: details.tipo,
            tmdbId: details.tmdbId,
            titulo: details.titulo,
            posterUrl: details.posterUrl,
            nota: result.nota,
            avaliacaoTexto: result.avaliacaoTexto,
          );
      final atualizado = await recommendationsRepo.getById(widget.id);
      final comments = await recommendationsRepo.comments(widget.id);
      if (!mounted) return;
      setState(() {
        _item = atualizado;
        _comments = comments;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Marcado como assistido com nota ${result.nota}.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(toApiException(e).message)),
      );
    } finally {
      if (mounted) setState(() => _markingWatched = false);
    }
  }

  void _openTrailer(String key) {
    showTrailerPlayer(context, key);
  }

  Future<void> _addToWatchlist() async {
    final details = _details;
    if (details == null) return;
    setState(() => _watchlistActionInFlight = true);
    try {
      await ref.read(watchlistRepositoryProvider).add(
            tipo: details.tipo,
            tmdbId: details.tmdbId,
            titulo: details.titulo,
            posterUrl: details.posterUrl,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Adicionado à lista de assistir mais tarde.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(toApiException(e).message)),
      );
    } finally {
      if (mounted) setState(() => _watchlistActionInFlight = false);
    }
  }

  Future<void> _markSkip() async {
    final details = _details;
    if (details == null) return;
    final motivo = await showSkipReasonDialog(context);
    if (!mounted || motivo == null) return;

    setState(() => _skipActionInFlight = true);
    try {
      await ref.read(naoAssistirRepositoryProvider).add(
            tipo: details.tipo,
            tmdbId: details.tmdbId,
            titulo: details.titulo,
            posterUrl: details.posterUrl,
            motivo: motivo,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Marcado como "não vou assistir".')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(toApiException(e).message)),
      );
    } finally {
      if (mounted) setState(() => _skipActionInFlight = false);
    }
  }

  Future<void> _openGallery() async {
    final details = _details;
    if (details == null || _loadingGallery) return;
    setState(() => _loadingGallery = true);
    try {
      final images = await ref.read(catalogRepositoryProvider).mediaImages(
            tipo: details.tipo.name,
            tmdbId: details.tmdbId,
          );
      if (!mounted) return;
      final urls = [...images.backdrops, ...images.posters];
      if (urls.isEmpty) {
        if (details.posterUrl != null) openFullscreenImage(context, details.posterUrl!);
        return;
      }
      openImageGallery(context, imageUrls: urls);
    } catch (e) {
      if (!mounted) return;
      if (details.posterUrl != null) {
        openFullscreenImage(context, details.posterUrl!);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(toApiException(e).message)),
        );
      }
    } finally {
      if (mounted) setState(() => _loadingGallery = false);
    }
  }

  Future<void> _sendComment() async {
    final texto = _commentController.text.trim();
    final error = Validators.comentario(texto);
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    setState(() => _sendingComment = true);
    try {
      await ref.read(recommendationsRepositoryProvider).addComment(
            recommendationId: widget.id,
            texto: texto,
          );
      final comments =
          await ref.read(recommendationsRepositoryProvider).comments(widget.id);
      if (!mounted) return;
      _commentController.clear();
      FocusScope.of(context).unfocus();
      setState(() {
        _comments = comments;
        _item = _item?.copyWith(comentariosCount: comments.length);
        _sendingComment = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _sendingComment = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(toApiException(e).message)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const DetailsSkeleton();
    }
    if (_error != null) {
      return DetailsErrorState(message: _error!, onRetry: _load);
    }

    final item = _item!;
    final details = _details!;
    final remetenteNome = item.remetente?.nome ?? 'Alguém';
    final destinoTexto = item.destino == null
        ? null
        : (item.destino!.tipo == 'grupo'
            ? 'Para o grupo ${item.destino!.nome}'
            : 'Para ${item.destino!.nome}');
    final watched = ref.watch(watchedProvider);
    final isWatched = watched.asData?.value.any(
          (a) => a.tipo == details.tipo && a.tmdbId == details.tmdbId,
        ) ??
        false;

    return SafeArea(
      top: false,
      bottom: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 100),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            BackdropHeader(
              heroTag: '${details.tipo.name}-${details.tmdbId}',
              titulo: details.titulo,
              backdropUrl: details.backdropUrl,
              posterUrl: details.posterUrl,
              ano: details.ano,
              notaMedia: details.notaMedia,
              duracao: details.duracao,
              onTapPoster: _openGallery,
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      GlassActionButton(
                        icon: item.curtiuEu ? Icons.favorite : Icons.favorite_border,
                        label: item.curtiuEu ? 'Curtido' : 'Curtir',
                        active: item.curtiuEu,
                        loading: _liking,
                        onTap: _toggleLike,
                      ),
                      GlassActionButton(
                        icon: isWatched ? Icons.check_circle : Icons.visibility_outlined,
                        label: isWatched ? 'Assistido' : 'Avisar que assistiu',
                        active: isWatched,
                        loading: _markingWatched || watched.isLoading,
                        onTap: _markAsWatched,
                      ),
                      GlassActionButton(
                        icon: Icons.send_outlined,
                        label: 'Recomendar',
                        onTap: () => showRecommendSheet(
                          context,
                          tipo: details.tipo,
                          tmdbId: details.tmdbId,
                          titulo: details.titulo,
                          posterUrl: details.posterUrl,
                          notaMedia: details.notaMedia,
                        ),
                      ),
                      if (details.trailerYoutubeKey != null)
                        GlassActionButton(
                          icon: Icons.play_circle_outline,
                          label: 'Ver trailer',
                          onTap: () => _openTrailer(details.trailerYoutubeKey!),
                        ),
                      GlassActionButton(
                        icon: Icons.watch_later_outlined,
                        label: 'Assistir mais tarde',
                        loading: _watchlistActionInFlight,
                        onTap: _addToWatchlist,
                      ),
                      GlassActionButton(
                        icon: Icons.block,
                        label: 'Não vou assistir',
                        loading: _skipActionInFlight,
                        onTap: _markSkip,
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  if (item.mensagem != null && item.mensagem!.isNotEmpty) ...[
                    Text('Mensagem', style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 8),
                    Text(item.mensagem!, style: Theme.of(context).textTheme.bodyMedium),
                    const SizedBox(height: 20),
                  ],
                  DetailsInfoSection(data: details),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      UserAvatar(
                        avatarUrl: item.remetente?.avatarUrl,
                        nome: remetenteNome,
                        radius: 12,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Recomendado por $remetenteNome',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                    ],
                  ),
                  if (destinoTexto != null) ...[
                    const SizedBox(height: 4),
                    Text(destinoTexto, style: Theme.of(context).textTheme.bodySmall),
                  ],
                  if (item.vistoPor.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    Text('Visto por', style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 12,
                      runSpacing: 8,
                      children: [
                        for (final v in item.vistoPor)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              UserAvatar(
                                avatarUrl: v.usuario.avatarUrl,
                                nome: v.usuario.nome,
                                radius: 10,
                              ),
                              const SizedBox(width: 6),
                              Text(v.usuario.nome, style: Theme.of(context).textTheme.bodySmall),
                            ],
                          ),
                      ],
                    ),
                  ],
                  if (item.avaliacoes.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    GroupRatingsSection(avaliacoes: item.avaliacoes),
                  ],
                  const SizedBox(height: 20),
                  const Divider(),
                  const SizedBox(height: 8),
                  Text(
                    _comments.isEmpty
                        ? 'Nenhum comentário ainda'
                        : '${_comments.length} comentário${_comments.length == 1 ? '' : 's'}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  if (_comments.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 16),
                      child: EmptyState(
                        icon: Icons.chat_bubble_outline,
                        message: 'Seja o primeiro a comentar.',
                      ),
                    )
                  else
                    for (final c in _comments) _CommentTile(comentario: c),
                  const SizedBox(height: 16),
                  _buildCommentInput(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCommentInput() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.glassBorder),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _commentController,
              textInputAction: TextInputAction.send,
              minLines: 1,
              maxLines: 4,
              decoration: const InputDecoration(
                hintText: 'Escreva um comentário...',
                border: InputBorder.none,
              ),
              onSubmitted: (_) => _sendComment(),
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            onPressed: _sendingComment ? null : _sendComment,
            icon: _sendingComment
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.send_rounded),
          ),
        ],
      ),
    );
  }
}

class _CommentTile extends StatelessWidget {
  const _CommentTile({required this.comentario});

  final Comentario comentario;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          UserAvatar(
            avatarUrl: comentario.usuario?.avatarUrl,
            nome: comentario.usuario?.nome ?? 'Usuário',
            radius: 16,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        comentario.usuario?.nome ?? 'Usuário',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                    ),
                    Text(
                      relativeTime(comentario.publicadoEm),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  comentario.texto,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
