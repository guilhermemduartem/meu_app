import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shimmer/shimmer.dart';

import '../../models/recomendacao.dart';
import '../../theme/app_theme.dart';

/// Diálogo de confirmação estilo iOS (`CupertinoAlertDialog`), pra ações
/// destrutivas/importantes (excluir grupo, remover membro etc.) em vez do
/// `AlertDialog` padrão do Material, que destoa do resto do app.
Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  String? message,
  List<InlineSpan>? richMessage,
  String confirmLabel = 'Confirmar',
  String cancelLabel = 'Cancelar',
  bool destructive = false,
}) async {
  assert(message != null || richMessage != null, 'Informe message ou richMessage');
  final result = await showCupertinoDialog<bool>(
    context: context,
    builder: (context) => CupertinoTheme(
      data: const CupertinoThemeData(
        brightness: Brightness.dark,
        primaryColor: AppColors.accent,
        scaffoldBackgroundColor: AppColors.background,
      ),
      child: CupertinoAlertDialog(
        title: Text(title),
        content: Padding(
          padding: const EdgeInsets.only(top: 8),
          child: richMessage != null
              ? Text.rich(TextSpan(children: richMessage))
              : Text(message!),
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(cancelLabel),
          ),
          CupertinoDialogAction(
            isDestructiveAction: destructive,
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    ),
  );
  return result ?? false;
}

/// Mensagem de sucesso centralizada na tela (ex. "removido com sucesso"),
/// some sozinha depois de um tempo — diferente do `SnackBar` (que fica
/// embaixo), usada quando a confirmação merece mais destaque.
const _successGreen = Color(0xFF34C759);

void showCenterSuccessMessage(
  BuildContext context, {
  String? message,
  List<InlineSpan>? richMessage,
}) {
  assert(message != null || richMessage != null, 'Informe message ou richMessage');
  final overlay = Overlay.of(context);
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (context) => Center(
      child: Material(
        color: Colors.transparent,
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 56),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 22),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.35),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.check_circle_rounded, color: _successGreen, size: 40),
              const SizedBox(height: 12),
              Text.rich(
                richMessage != null ? TextSpan(children: richMessage) : TextSpan(text: message),
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.textPrimary, fontSize: 15),
              ),
            ],
          ),
        ),
      ),
    ),
  );
  overlay.insert(entry);
  Future.delayed(const Duration(milliseconds: 2900), () {
    if (entry.mounted) entry.remove();
  });
}

/// Widgets e helpers pequenos compartilhados pelas telas sociais
/// (recomendar, detalhe de recomendação, grupos, amigos, perfil,
/// notificações). Mantido aqui (área da equipe de telas sociais) para
/// evitar duplicação sem tocar em `lib/theme` ou `lib/core`.

/// Formata [dateTime] como tempo relativo curto em pt-BR, usado em
/// comentários e notificações (ex. "há 5 min", "ontem", "12/03/2026").
String relativeTime(DateTime dateTime) {
  final now = DateTime.now();
  final diff = now.difference(dateTime);
  if (diff.isNegative || diff.inSeconds < 60) return 'agora mesmo';
  if (diff.inMinutes < 60) return 'há ${diff.inMinutes} min';
  if (diff.inHours < 24) return 'há ${diff.inHours} h';
  if (diff.inDays == 1) return 'ontem';
  if (diff.inDays < 7) return 'há ${diff.inDays} dias';
  return DateFormat('dd/MM/yyyy').format(dateTime);
}

/// Avatar circular com fallback de iniciais quando não há [avatarUrl].
class UserAvatar extends StatelessWidget {
  const UserAvatar({
    super.key,
    this.avatarUrl,
    required this.nome,
    this.radius = 20,
  });

  final String? avatarUrl;
  final String nome;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final trimmed = nome.trim();
    final initials = trimmed.isEmpty
        ? '?'
        : trimmed
            .split(RegExp(r'\s+'))
            .take(2)
            .map((s) => s.isNotEmpty ? s[0] : '')
            .join()
            .toUpperCase();
    if (avatarUrl != null && avatarUrl!.isNotEmpty) {
      return CircleAvatar(
        radius: radius,
        backgroundColor: AppColors.surface,
        backgroundImage: CachedNetworkImageProvider(avatarUrl!),
      );
    }
    return CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.accent.withValues(alpha: 0.25),
      child: Text(
        initials,
        style: TextStyle(
          color: AppColors.textPrimary,
          fontWeight: FontWeight.w600,
          fontSize: radius * 0.7,
        ),
      ),
    );
  }
}

/// Avatar circular de grupo: foto (`imagem_url`) ou ícone de fallback.
class GroupAvatar extends StatelessWidget {
  const GroupAvatar({super.key, this.imagemUrl, this.radius = 24});

  final String? imagemUrl;
  final double radius;

  @override
  Widget build(BuildContext context) {
    if (imagemUrl != null && imagemUrl!.isNotEmpty) {
      return CircleAvatar(
        radius: radius,
        backgroundColor: AppColors.surface,
        backgroundImage: CachedNetworkImageProvider(imagemUrl!),
      );
    }
    return CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.accent,
      child: Icon(Icons.groups_rounded, color: Colors.white, size: radius),
    );
  }
}

/// Estado vazio amigável reutilizável.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.message,
    this.action,
  });

  final IconData icon;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: AppColors.textSecondary),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            if (action != null) ...[const SizedBox(height: 16), action!],
          ],
        ),
      ),
    );
  }
}

/// Estado de erro amigável com botão de retry.
class ErrorRetryState extends StatelessWidget {
  const ErrorRetryState({
    super.key,
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 48, color: AppColors.error),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 16),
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

/// Placeholder shimmer para listas em carregamento.
class ShimmerList extends StatelessWidget {
  const ShimmerList({
    super.key,
    this.itemCount = 5,
    this.itemHeight = 88,
    this.padding = const EdgeInsets.all(16),
  });

  final int itemCount;
  final double itemHeight;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: AppColors.surface,
      highlightColor: AppColors.surface.withValues(alpha: 0.5),
      child: ListView.separated(
        padding: padding,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: itemCount,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (_, _) => Container(
          height: itemHeight,
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
    );
  }
}

/// Placeholder shimmer para grades (ex. pôsteres de assistidos).
class ShimmerGrid extends StatelessWidget {
  const ShimmerGrid({super.key, this.itemCount = 6});

  final int itemCount;

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: AppColors.surface,
      highlightColor: AppColors.surface.withValues(alpha: 0.5),
      child: GridView.builder(
        padding: const EdgeInsets.all(16),
        physics: const NeverScrollableScrollPhysics(),
        itemCount: itemCount,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 0.62,
        ),
        itemBuilder: (_, _) => Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }
}

/// Estrelas de nota (1–5), somente leitura.
class RatingStars extends StatelessWidget {
  const RatingStars({super.key, required this.nota, this.size = 14});

  final int? nota;
  final double size;

  @override
  Widget build(BuildContext context) {
    final value = nota ?? 0;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (i) {
        return Icon(
          i < value ? Icons.star_rounded : Icons.star_outline_rounded,
          size: size,
          color: i < value ? Colors.amber : AppColors.textSecondary,
        );
      }),
    );
  }
}

/// Card compacto de recomendação (usado em grupos e no perfil), sem vidro
/// (é conteúdo de lista, não navegação/sobreposição).
class RecommendationCompactCard extends StatelessWidget {
  const RecommendationCompactCard({
    super.key,
    required this.recomendacao,
    required this.subtitle,
    required this.onTap,
  });

  final Recomendacao recomendacao;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = recomendacao;
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: SizedBox(
                  width: 48,
                  height: 68,
                  child: r.posterUrl != null
                      ? CachedNetworkImage(
                          imageUrl: r.posterUrl!,
                          fit: BoxFit.cover,
                          errorWidget: (_, _, _) => _fallback(),
                        )
                      : _fallback(),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      r.titulo,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(Icons.favorite, size: 14, color: AppColors.textSecondary),
                        const SizedBox(width: 4),
                        Text('${r.curtidasCount}', style: Theme.of(context).textTheme.bodySmall),
                        const SizedBox(width: 12),
                        const Icon(Icons.chat_bubble_outline, size: 14, color: AppColors.textSecondary),
                        const SizedBox(width: 4),
                        Text('${r.comentariosCount}', style: Theme.of(context).textTheme.bodySmall),
                      ],
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: AppColors.textSecondary),
            ],
          ),
        ),
      ),
    );
  }

  Widget _fallback() => Container(
        color: AppColors.surface,
        child: const Icon(Icons.movie_outlined, color: AppColors.textSecondary),
      );
}
