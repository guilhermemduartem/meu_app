import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';
import '../../providers/repository_providers.dart';
import '../../widgets/fullscreen_image_viewer.dart';
import '../recommend/recommend_sheet.dart';
import 'details_providers.dart';
import 'widgets/action_buttons.dart';
import 'widgets/backdrop_header.dart';
import 'widgets/details_info_section.dart';
import 'widgets/details_state_views.dart';
import 'widgets/rating_dialog.dart';
import 'widgets/trailer_player.dart';

/// Rota `/details/:tipo/:id` — `tipo` é `filme` ou `serie`, `id` é o
/// `tmdb_id` do item (tela 4 da spec). `grupoId`, quando vindo de um card
/// de recomendação de grupo, traz quem recomendou e as avaliações do grupo.
class DetailsScreen extends ConsumerWidget {
  const DetailsScreen({super.key, required this.tipo, required this.id, this.grupoId});

  final String tipo;
  final int id;
  final int? grupoId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final args = (tipo, id, grupoId);
    final detailsAsync = ref.watch(detailsProvider(args));

    return Scaffold(
      body: detailsAsync.when(
        loading: () => const DetailsSkeleton(),
        error: (error, stackTrace) {
          final apiError = toApiException(error);
          return DetailsErrorState(
            message: apiError.message,
            isTmdbUnavailable: apiError.statusCode == 502,
            onRetry: () => ref.invalidate(detailsProvider(args)),
          );
        },
        data: (data) => _DetailsBody(data: data),
      ),
    );
  }
}

class _DetailsBody extends ConsumerStatefulWidget {
  const _DetailsBody({required this.data});

  final DetailsData data;

  @override
  ConsumerState<_DetailsBody> createState() => _DetailsBodyState();
}

class _DetailsBodyState extends ConsumerState<_DetailsBody> {
  bool _watchedActionInFlight = false;
  bool _watchlistActionInFlight = false;
  bool _skipActionInFlight = false;
  bool _loadingGallery = false;

  Future<void> _toggleWatched(bool isWatched) async {
    final data = widget.data;
    final notifier = ref.read(watchedProvider.notifier);
    setState(() => _watchedActionInFlight = true);
    try {
      if (isWatched) {
        await notifier.unmarkWatched(tipo: data.tipo, tmdbId: data.tmdbId);
      } else {
        final result = await showRatingDialog(context);
        if (!mounted) return;
        await notifier.markWatched(
          tipo: data.tipo,
          tmdbId: data.tmdbId,
          titulo: data.titulo,
          posterUrl: data.posterUrl,
          nota: result?.nota,
          avaliacaoTexto: result?.avaliacaoTexto,
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(toApiException(e).message)),
        );
      }
    } finally {
      if (mounted) setState(() => _watchedActionInFlight = false);
    }
  }

  Future<void> _addToWatchlist() async {
    final data = widget.data;
    setState(() => _watchlistActionInFlight = true);
    try {
      await ref.read(watchlistRepositoryProvider).add(
            tipo: data.tipo,
            tmdbId: data.tmdbId,
            titulo: data.titulo,
            posterUrl: data.posterUrl,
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
    final data = widget.data;
    final motivo = await showSkipReasonDialog(context);
    if (!mounted || motivo == null) return;

    setState(() => _skipActionInFlight = true);
    try {
      await ref.read(naoAssistirRepositoryProvider).add(
            tipo: data.tipo,
            tmdbId: data.tmdbId,
            titulo: data.titulo,
            posterUrl: data.posterUrl,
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

  void _openTrailer(String key) {
    showTrailerPlayer(context, key);
  }

  Future<void> _openGallery() async {
    final data = widget.data;
    if (_loadingGallery) return;
    setState(() => _loadingGallery = true);
    try {
      final images = await ref.read(catalogRepositoryProvider).mediaImages(
            tipo: data.tipo.name,
            tmdbId: data.tmdbId,
          );
      if (!mounted) return;
      final urls = [...images.backdrops, ...images.posters];
      if (urls.isEmpty) {
        if (data.posterUrl != null) openFullscreenImage(context, data.posterUrl!);
        return;
      }
      openImageGallery(context, imageUrls: urls);
    } catch (e) {
      if (!mounted) return;
      if (data.posterUrl != null) {
        openFullscreenImage(context, data.posterUrl!);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(toApiException(e).message)),
        );
      }
    } finally {
      if (mounted) setState(() => _loadingGallery = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final watchedAsync = ref.watch(watchedProvider);
    final watchedList = watchedAsync.asData?.value;
    final isWatched = watchedList != null &&
        watchedList.any((a) => a.tipo == data.tipo && a.tmdbId == data.tmdbId);
    final heroTag = '${data.tipo.name}-${data.tmdbId}';

    return SafeArea(
      top: false,
      bottom: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 100),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            BackdropHeader(
              heroTag: heroTag,
              titulo: data.titulo,
              backdropUrl: data.backdropUrl,
              posterUrl: data.posterUrl,
              ano: data.ano,
              notaMedia: data.notaMedia,
              duracao: data.duracao,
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
                        icon: isWatched ? Icons.check_circle : Icons.check_circle_outline,
                        label: isWatched ? 'Assistido ✓' : 'Assistido',
                        active: isWatched,
                        loading: _watchedActionInFlight || watchedAsync.isLoading,
                        onTap: () => _toggleWatched(isWatched),
                      ),
                      GlassActionButton(
                        icon: Icons.send_outlined,
                        label: 'Recomendar',
                        onTap: () => showRecommendSheet(
                          context,
                          tipo: data.tipo,
                          tmdbId: data.tmdbId,
                          titulo: data.titulo,
                          posterUrl: data.posterUrl,
                          notaMedia: data.notaMedia,
                        ),
                      ),
                      if (data.trailerYoutubeKey != null)
                        GlassActionButton(
                          icon: Icons.play_circle_outline,
                          label: 'Ver trailer',
                          onTap: () => _openTrailer(data.trailerYoutubeKey!),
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
                  DetailsInfoSection(data: data),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
