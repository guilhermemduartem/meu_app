import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';
import '../../models/assistido.dart';
import '../../models/usuario.dart';
import '../../providers/repository_providers.dart';
import '../../theme/app_theme.dart';
import '../recommendation/social_widgets.dart';

const _meses = [
  'janeiro',
  'fevereiro',
  'março',
  'abril',
  'maio',
  'junho',
  'julho',
  'agosto',
  'setembro',
  'outubro',
  'novembro',
  'dezembro',
];

String _membroDesde(DateTime? data) {
  if (data == null) return '';
  return 'Membro desde ${_meses[data.month - 1]} de ${data.year}';
}

/// Busca o perfil público de outro usuário (`GET /users/:id`).
final publicProfileProvider =
    FutureProvider.autoDispose.family<Usuario, int>((ref, id) async {
  final repo = ref.watch(usersRepositoryProvider);
  return repo.perfil(id);
});

/// Filmes/séries que esse usuário já assistiu (`GET /users/:id/watched`) —
/// só retorna algo se forem amigos (ou o próprio usuário).
final publicWatchedProvider =
    FutureProvider.autoDispose.family<List<Assistido>, int>((ref, id) async {
  final repo = ref.watch(usersRepositoryProvider);
  return repo.watchedDe(id);
});

/// Rota `/users/:id` — perfil público de um membro de grupo ou amigo.
class PublicProfileScreen extends ConsumerWidget {
  const PublicProfileScreen({super.key, required this.id});

  final int id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final usuarioAsync = ref.watch(publicProfileProvider(id));

    return Scaffold(
      appBar: AppBar(title: const Text('Perfil')),
      body: usuarioAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => ErrorRetryState(
          message: toApiException(error).message,
          onRetry: () => ref.invalidate(publicProfileProvider(id)),
        ),
        data: (usuario) => _PublicProfileBody(usuario: usuario, id: id),
      ),
    );
  }
}

class _PublicProfileBody extends ConsumerWidget {
  const _PublicProfileBody({required this.usuario, required this.id});

  final Usuario usuario;
  final int id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final watchedAsync = ref.watch(publicWatchedProvider(id));

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                UserAvatar(avatarUrl: usuario.avatarUrl, nome: usuario.nome, radius: 48),
                const SizedBox(height: 16),
                Text(usuario.nome, style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 4),
                Text(
                  _membroDesde(usuario.criadoEm),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                if (usuario.bio != null && usuario.bio!.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text(
                    usuario.bio!,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
                const SizedBox(height: 24),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text('Assistidos', style: Theme.of(context).textTheme.titleMedium),
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
        watchedAsync.when(
          loading: () => const SliverToBoxAdapter(child: ShimmerGrid()),
          error: (error, stackTrace) => SliverToBoxAdapter(
            child: ErrorRetryState(
              message: toApiException(error).message,
              onRetry: () => ref.invalidate(publicWatchedProvider(id)),
            ),
          ),
          data: (assistidos) {
            if (assistidos.isEmpty) {
              return const SliverToBoxAdapter(
                child: EmptyState(
                  icon: Icons.visibility_off_outlined,
                  message: 'Ainda não assistiu nada por aqui.',
                ),
              );
            }
            return SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
              sliver: SliverGrid(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 0.6,
                ),
                delegate: SliverChildBuilderDelegate(
                  (context, i) => _WatchedPoster(assistido: assistidos[i]),
                  childCount: assistidos.length,
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

class _WatchedPoster extends StatelessWidget {
  const _WatchedPoster({required this.assistido});

  final Assistido assistido;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: assistido.posterUrl != null
                ? CachedNetworkImage(
                    imageUrl: assistido.posterUrl!,
                    fit: BoxFit.cover,
                    width: double.infinity,
                    errorWidget: (context, url, error) => _fallback(),
                  )
                : _fallback(),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          assistido.titulo,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.bodySmall,
        ),
        RatingStars(nota: assistido.nota, size: 12),
      ],
    );
  }

  Widget _fallback() => Container(
        color: AppColors.surface,
        child: const Icon(Icons.movie_outlined, color: AppColors.textSecondary),
      );
}
