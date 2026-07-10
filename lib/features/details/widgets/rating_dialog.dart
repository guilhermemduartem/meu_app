import 'package:flutter/material.dart';

import '../../../theme/app_theme.dart';

/// Resultado do diálogo de nota: nota (1–5) e um texto de avaliação
/// opcional — distinto de comentário (que é sobre conversar a respeito do
/// item, não sobre a experiência de quem assistiu).
class RatingResult {
  const RatingResult({required this.nota, this.avaliacaoTexto});

  final int nota;
  final String? avaliacaoTexto;
}

/// Diálogo de nota (1–5 estrelas) + texto de avaliação opcional, mostrado
/// ao marcar algo como assistido. Retorna `null` se o usuário pular.
Future<RatingResult?> showRatingDialog(BuildContext context) {
  int? selected;
  final avaliacaoController = TextEditingController();
  return showDialog<RatingResult?>(
    context: context,
    builder: (context) {
      return StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            backgroundColor: AppColors.surface,
            title: const Text('Quer dar uma nota?'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 1; i <= 5; i++)
                      IconButton(
                        onPressed: () => setState(() => selected = i),
                        icon: Icon(
                          (selected ?? 0) >= i ? Icons.star_rounded : Icons.star_border_rounded,
                          color: Colors.amber,
                          size: 30,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: avaliacaoController,
                  minLines: 1,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    hintText: 'Sua avaliação (opcional)',
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(null),
                child: const Text('Pular'),
              ),
              ElevatedButton(
                onPressed: selected == null
                    ? null
                    : () => Navigator.of(context).pop(
                          RatingResult(
                            nota: selected!,
                            avaliacaoTexto: avaliacaoController.text.trim().isEmpty
                                ? null
                                : avaliacaoController.text.trim(),
                          ),
                        ),
                child: const Text('Salvar'),
              ),
            ],
          );
        },
      );
    },
  );
}

/// Diálogo de "Não vou assistir": só um motivo obrigatório, sem nota — é o
/// oposto de assistido, não uma variação dele. Retorna `null` se cancelado.
Future<String?> showSkipReasonDialog(BuildContext context) {
  final motivoController = TextEditingController();
  return showDialog<String?>(
    context: context,
    builder: (context) {
      return StatefulBuilder(
        builder: (context, setState) {
          final motivo = motivoController.text.trim();
          return AlertDialog(
            backgroundColor: AppColors.surface,
            title: const Text('Não vou assistir'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Conte rapidamente por quê — isso não conta como avaliação.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: motivoController,
                  autofocus: true,
                  minLines: 1,
                  maxLines: 3,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    hintText: 'Ex.: não curto esse gênero, já vi coisa parecida...',
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(null),
                child: const Text('Cancelar'),
              ),
              ElevatedButton(
                onPressed: motivo.isEmpty
                    ? null
                    : () => Navigator.of(context).pop(motivo),
                child: const Text('Confirmar'),
              ),
            ],
          );
        },
      );
    },
  );
}
