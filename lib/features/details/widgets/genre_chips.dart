import 'package:flutter/material.dart';

import '../../../theme/app_theme.dart';

/// Chips de gêneros exibidos abaixo do cabeçalho de detalhes.
class GenreChips extends StatelessWidget {
  const GenreChips({super.key, required this.generos});

  final List<String> generos;

  @override
  Widget build(BuildContext context) {
    if (generos.isEmpty) return const SizedBox.shrink();
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final genero in generos)
          Chip(
            label: Text(genero),
            backgroundColor: AppColors.surface,
            side: const BorderSide(color: AppColors.glassBorder),
            labelStyle: const TextStyle(color: AppColors.textPrimary, fontSize: 12),
            visualDensity: VisualDensity.compact,
          ),
      ],
    );
  }
}
