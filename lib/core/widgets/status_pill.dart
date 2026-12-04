import 'package:flutter/material.dart';
import 'package:meal_time/core/theme/app_colors.dart';

enum StatusPillTone { emerald, amber, neutral }

/// Compact status pill with subtle tinted background and crisp typography.
class StatusPill extends StatelessWidget {
  const StatusPill({
    super.key,
    required this.label,
    required this.tone,
    this.icon,
  });

  final String label;
  final StatusPillTone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    final theme = Theme.of(context);

    final (Color bg, Color border, Color fg) = switch (tone) {
      StatusPillTone.emerald => (
          semantic.completedSurface,
          semantic.completedBorder,
          semantic.completedForeground,
        ),
      StatusPillTone.amber => (
          semantic.warningSurface,
          semantic.warningBorder,
          semantic.warningForeground,
        ),
      StatusPillTone.neutral => (
          semantic.subtleFill,
          semantic.border,
          semantic.textSecondary,
        ),
    };

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: border, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: fg),
            const SizedBox(width: 5),
          ],
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall?.copyWith(
                color: fg,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.1,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
