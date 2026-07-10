import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../models/item_busca.dart';
import 'widgets/poster_grid_item.dart';

/// Args passados via `extra` do go_router para [ExploreCategoryScreen].
class ExploreCategoryArgs {
  const ExploreCategoryArgs({required this.titulo, required this.itens});

  final String titulo;
  final List<ItemBusca> itens;
}

/// "Ver todos" de uma categoria da home de Explorar: mesma lista do
/// carrossel, em grid de 2 colunas, descendo.
class ExploreCategoryScreen extends StatelessWidget {
  const ExploreCategoryScreen({super.key, required this.titulo, required this.itens});

  final String titulo;
  final List<ItemBusca> itens;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(titulo)),
      body: GridView.builder(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 16,
          crossAxisSpacing: 12,
          childAspectRatio: 0.58,
        ),
        itemCount: itens.length,
        itemBuilder: (context, index) {
          final item = itens[index];
          return PosterGridItem(
            item: item,
            onTap: () => context.push('/details/${item.tipo}/${item.tmdbId}'),
          );
        },
      ),
    );
  }
}
