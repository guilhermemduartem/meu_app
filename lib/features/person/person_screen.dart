import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api_client.dart';
import '../../models/pessoa.dart';
import '../../theme/app_theme.dart';
import '../details/widgets/details_state_views.dart';
import 'person_providers.dart';

/// Rota `/person/:id` — perfil de ator, diretor, roteirista etc., com
/// biografia e filmografia completa (tela 4 da lista de melhorias).
class PersonScreen extends ConsumerWidget {
  const PersonScreen({super.key, required this.id});

  final int id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pessoaAsync = ref.watch(personProvider(id));

    return Scaffold(
      body: pessoaAsync.when(
        loading: () => const DetailsSkeleton(),
        error: (error, stackTrace) {
          final apiError = toApiException(error);
          return DetailsErrorState(
            message: apiError.message,
            isTmdbUnavailable: apiError.statusCode == 502,
            onRetry: () => ref.invalidate(personProvider(id)),
          );
        },
        data: (pessoa) => _PersonBody(pessoa: pessoa),
      ),
    );
  }
}

class _PersonBody extends StatelessWidget {
  const _PersonBody({required this.pessoa});

  final PessoaDetalhes pessoa;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: CustomScrollView(
        slivers: [
          SliverAppBar(
            title: Text(pessoa.nome),
            pinned: true,
          ),
          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: SizedBox(
                        width: 96,
                        height: 128,
                        child: pessoa.fotoUrl != null
                            ? CachedNetworkImage(
                                imageUrl: pessoa.fotoUrl!,
                                fit: BoxFit.cover,
                              )
                            : Container(
                                color: AppColors.surface,
                                child: const Icon(
                                  Icons.person_outline,
                                  size: 40,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(pessoa.nome, style: Theme.of(context).textTheme.titleLarge),
                          if (pessoa.nascimento != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              'Nascimento: ${pessoa.nascimento}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
                if (pessoa.biografia != null && pessoa.biografia!.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  Text('Biografia', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 8),
                  Text(pessoa.biografia!, style: Theme.of(context).textTheme.bodyMedium),
                ],
                const SizedBox(height: 20),
                Text('Filmografia', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 12),
              ]),
            ),
          ),
          if (pessoa.filmografia.isEmpty)
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Center(
                  child: Text(
                    'Nenhum crédito encontrado.',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
              sliver: SliverGrid(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisSpacing: 16,
                  crossAxisSpacing: 12,
                  childAspectRatio: 0.56,
                ),
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final credito = pessoa.filmografia[index];
                    return _CreditoItem(credito: credito);
                  },
                  childCount: pessoa.filmografia.length,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _CreditoItem extends StatelessWidget {
  const _CreditoItem({required this.credito});

  final CreditoFilmografia credito;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => context.push('/details/${credito.tipo}/${credito.tmdbId}'),
      borderRadius: BorderRadius.circular(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: AspectRatio(
                aspectRatio: 2 / 3,
                child: credito.posterUrl != null
                    ? CachedNetworkImage(
                        imageUrl: credito.posterUrl!,
                        fit: BoxFit.cover,
                        errorWidget: (_, _, _) => _fallback(),
                      )
                    : _fallback(),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            credito.titulo,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          if (credito.funcao != null)
            Text(
              credito.funcao!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall,
            ),
        ],
      ),
    );
  }

  Widget _fallback() => Container(
        color: AppColors.surface,
        child: const Icon(Icons.movie_outlined, color: AppColors.textSecondary),
      );
}
