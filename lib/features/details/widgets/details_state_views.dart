import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

import '../../../theme/app_theme.dart';

/// Skeleton (shimmer) da tela de detalhes durante o carregamento.
class DetailsSkeleton extends StatelessWidget {
  const DetailsSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: AppColors.surface,
      highlightColor: AppColors.surface.withValues(alpha: 0.5),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 240, 16, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(height: 20, width: 220, color: Colors.white),
            const SizedBox(height: 12),
            Container(height: 14, width: 140, color: Colors.white),
            const SizedBox(height: 24),
            Container(height: 90, width: double.infinity, color: Colors.white),
          ],
        ),
      ),
    );
  }
}

/// Estado de erro da tela de detalhes, com tratamento amigável para 502
/// (TMDB indisponível por falta de chave configurada no backend).
class DetailsErrorState extends StatelessWidget {
  const DetailsErrorState({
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
                  ? 'Configure a chave do TMDB no servidor para ver este conteúdo.'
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
