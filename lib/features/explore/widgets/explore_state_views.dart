import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shimmer/shimmer.dart';

import '../../../core/api_client.dart';
import '../../../theme/app_theme.dart';
import '../explore_providers.dart';
import 'poster_carousel.dart';
import 'social_poster_carousel.dart';

/// Estado inicial (antes de pesquisar) da tela Explorar: primeiro o que os
/// amigos já assistiram/querem assistir (se houver), depois as 3 listas
/// fixas — filmes populares, séries populares e filmes lançamentos.
class ExploreInitialState extends ConsumerWidget {
  const ExploreInitialState({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final home = ref.watch(exploreHomeProvider);
    final watchedByFriends = ref.watch(watchedByFriendsProvider);
    final wishlistByFriends = ref.watch(wishlistByFriendsProvider);

    return home.when(
      loading: () => const ExploreHomeSkeleton(),
      error: (error, _) {
        final apiError = toApiException(error);
        return ExploreErrorState(
          message: apiError.message,
          isTmdbUnavailable: apiError.statusCode == 502,
          onRetry: () => ref.invalidate(exploreHomeProvider),
        );
      },
      data: (data) => ListView(
        padding: const EdgeInsets.only(top: 8, bottom: 100),
        children: [
          // Listas sociais são um bônus — se ainda não carregaram ou
          // falharam (ex. sem amigos ainda), não bloqueia o resto da tela.
          watchedByFriends.maybeWhen(
            data: (itens) => itens.isEmpty
                ? const SizedBox.shrink()
                : Padding(
                    padding: const EdgeInsets.only(bottom: 24),
                    child: SocialPosterCarousel(
                      titulo: 'Seus amigos já assistiram',
                      itens: itens,
                    ),
                  ),
            orElse: () => const SizedBox.shrink(),
          ),
          wishlistByFriends.maybeWhen(
            data: (itens) => itens.isEmpty
                ? const SizedBox.shrink()
                : Padding(
                    padding: const EdgeInsets.only(bottom: 24),
                    child: SocialPosterCarousel(
                      titulo: 'Seus amigos querem assistir',
                      itens: itens,
                    ),
                  ),
            orElse: () => const SizedBox.shrink(),
          ),
          PosterCarousel(
            titulo: 'Filmes populares',
            itens: data.filmesPopulares,
          ),
          const SizedBox(height: 24),
          PosterCarousel(
            titulo: 'Séries populares',
            itens: data.seriesPopulares,
          ),
          const SizedBox(height: 24),
          PosterCarousel(
            titulo: 'Lançamentos',
            itens: data.filmesLancamentos,
          ),
        ],
      ),
    );
  }
}

/// Skeleton (shimmer) das 3 listas da home de Explorar, exibido enquanto
/// [exploreHomeProvider] carrega.
class ExploreHomeSkeleton extends StatelessWidget {
  const ExploreHomeSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: AppColors.surface,
      highlightColor: AppColors.surface.withValues(alpha: 0.5),
      child: ListView(
        padding: const EdgeInsets.only(top: 8, bottom: 100),
        children: List.generate(3, (_) => const _CarouselSkeletonRow()),
      ),
    );
  }
}

class _CarouselSkeletonRow extends StatelessWidget {
  const _CarouselSkeletonRow();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              width: 140,
              height: 18,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 230,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: 5,
              separatorBuilder: (context, index) => const SizedBox(width: 12),
              itemBuilder: (context, index) => Container(
                width: 130,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Estado vazio (sem resultados) da tela Explorar.
class ExploreEmptyState extends StatelessWidget {
  const ExploreEmptyState({super.key, required this.query});

  final String query;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.search_off,
              size: 56,
              color: AppColors.textSecondary,
            ),
            const SizedBox(height: 16),
            Text(
              'Nenhum resultado para "$query"',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          ],
        ),
      ),
    );
  }
}

/// Estado de erro da tela Explorar, com botão de retry. Trata 502 (TMDB sem
/// chave configurada) com mensagem amigável dedicada.
class ExploreErrorState extends StatelessWidget {
  const ExploreErrorState({
    super.key,
    required this.message,
    this.isTmdbUnavailable = false,
    required this.onRetry,
  });

  final String message;
  final bool isTmdbUnavailable;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isTmdbUnavailable ? Icons.cloud_off : Icons.error_outline,
              size: 48,
              color: AppColors.error,
            ),
            const SizedBox(height: 16),
            Text(
              isTmdbUnavailable
                  ? 'Configure a chave do TMDB no servidor para pesquisar.'
                  : message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: 20),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Tentar novamente'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Grid de skeletons (shimmer) exibido enquanto a busca está em andamento.
class ExploreSkeletonGrid extends StatelessWidget {
  const ExploreSkeletonGrid({super.key});

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: AppColors.surface,
      highlightColor: AppColors.surface.withValues(alpha: 0.5),
      child: GridView.builder(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 160,
          mainAxisSpacing: 16,
          crossAxisSpacing: 12,
          childAspectRatio: 0.58,
        ),
        itemCount: 9,
        itemBuilder: (context, index) => Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
    );
  }
}
