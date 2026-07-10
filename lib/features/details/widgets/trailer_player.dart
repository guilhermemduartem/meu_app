import 'package:flutter/material.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';

import '../../../theme/app_theme.dart';

/// Toca o trailer do YouTube DENTRO do app (bottom sheet com player), em
/// vez de abrir o navegador ou o app do YouTube.
void showTrailerPlayer(BuildContext context, String youtubeKey) {
  final controller = YoutubePlayerController.fromVideoId(
    videoId: youtubeKey,
    autoPlay: true,
  );

  showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.background,
    isScrollControlled: true,
    builder: (context) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: AspectRatio(
            aspectRatio: 16 / 9,
            child: YoutubePlayer(controller: controller),
          ),
        ),
      );
    },
  ).whenComplete(controller.close);
}
