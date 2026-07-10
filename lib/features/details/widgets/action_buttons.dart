import 'package:flutter/material.dart';

import '../../../theme/app_theme.dart';
import '../../../theme/glass.dart';

/// Botão de ação em vidro (spec: Liquid Glass em FAB/botões de ação em
/// detalhes), usado para "Assistido", "Recomendar" e "Ver trailer".
class GlassActionButton extends StatelessWidget {
  const GlassActionButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.active = false,
    this.loading = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool active;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final contentColor = active ? AppColors.accent : AppColors.textPrimary;
    return GlassContainer(
      borderRadius: BorderRadius.circular(16),
      color: active
          ? AppColors.accent.withValues(alpha: 0.24)
          : AppColors.glassWhite,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: loading ? null : onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (loading)
                  SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: contentColor,
                    ),
                  )
                else
                  Icon(icon, color: contentColor, size: 16),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: TextStyle(
                    color: contentColor,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
