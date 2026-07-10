import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../models/item_busca.dart';
import '../explore_category_screen.dart';
import 'poster_grid_item.dart';

/// Uma das listas horizontais ("carrossel") da home de Explorar: título +
/// pôsteres navegáveis lateralmente.
class PosterCarousel extends StatelessWidget {
  const PosterCarousel({super.key, required this.titulo, required this.itens});

  final String titulo;
  final List<ItemBusca> itens;

  @override
  Widget build(BuildContext context) {
    if (itens.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 16, right: 4),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  titulo,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              TextButton(
                onPressed: () => context.push(
                  '/explore/categoria',
                  extra: ExploreCategoryArgs(titulo: titulo, itens: itens),
                ),
                child: const Text('Ver todos'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 230,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: itens.length,
            separatorBuilder: (context, index) => const SizedBox(width: 12),
            itemBuilder: (context, index) {
              final item = itens[index];
              return SizedBox(
                width: 130,
                child: PosterGridItem(
                  item: item,
                  onTap: () =>
                      context.push('/details/${item.tipo}/${item.tmdbId}'),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
