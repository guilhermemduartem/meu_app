import 'package:flutter/material.dart';

/// Estrela dourada + nota (`nota_media`, vinda do TMDB `vote_average`).
class TmdbRatingBadge extends StatelessWidget {
  const TmdbRatingBadge({super.key, required this.nota});

  final double nota;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.star_rounded, color: Colors.amber, size: 16),
        const SizedBox(width: 2),
        Text(
          nota.toStringAsFixed(1),
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
