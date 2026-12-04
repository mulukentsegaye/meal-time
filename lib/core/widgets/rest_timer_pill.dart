import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meal_time/core/providers/app_providers.dart';
import 'package:meal_time/core/theme/app_colors.dart';
import 'package:meal_time/core/utils/time_utils.dart';

/// Minimal floating 60s / 90s rest timer pill pinned at the bottom of workout views.
class RestTimerPill extends ConsumerWidget {
  const RestTimerPill({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final timerState = ref.watch(restTimerProvider);
    final notifier = ref.read(restTimerProvider.notifier);

    ref.listen<RestTimerState>(restTimerProvider, (prev, next) {
      if (prev != null && !prev.completedJustNow && next.completedJustNow) {
        HapticFeedback.mediumImpact();
      }
    });

    if (!timerState.isVisible) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final semantic = context.semanticColors;
    final isDone = timerState.completedJustNow;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: isDone ? semantic.completedSurface : theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: isDone ? semantic.completedBorder : semantic.border,
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isDone ? Icons.check_circle_rounded : Icons.timer_outlined,
            size: 18,
            color: isDone
                ? semantic.completedForeground
                : theme.colorScheme.primary,
          ),
          const SizedBox(width: 8),
          Text(
            isDone
                ? 'Rest done'
                : TimeUtils.formatDurationMmSs(timerState.remainingSeconds),
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
              color: isDone
                  ? semantic.completedForeground
                  : theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(width: 10),
          _PresetChip(
            label: '60s',
            selected: timerState.presetSeconds == 60,
            onTap: () {
              HapticFeedback.selectionClick();
              notifier.togglePreset(60);
            },
          ),
          const SizedBox(width: 4),
          _PresetChip(
            label: '90s',
            selected: timerState.presetSeconds == 90,
            onTap: () {
              HapticFeedback.selectionClick();
              notifier.togglePreset(90);
            },
          ),
          const SizedBox(width: 8),
          InkWell(
            borderRadius: BorderRadius.circular(999),
            onTap: () {
              HapticFeedback.lightImpact();
              notifier.togglePlayPause();
            },
            child: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: theme.colorScheme.primary,
                shape: BoxShape.circle,
              ),
              child: Icon(
                timerState.isRunning
                    ? Icons.pause_rounded
                    : Icons.play_arrow_rounded,
                size: 18,
                color: theme.colorScheme.onPrimary,
              ),
            ),
          ),
          const SizedBox(width: 4),
          IconButton(
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
            tooltip: 'Reset timer',
            onPressed: notifier.reset,
            icon: Icon(
              Icons.refresh_rounded,
              size: 18,
              color: semantic.textSecondary,
            ),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
            tooltip: 'Close timer',
            onPressed: notifier.dismiss,
            icon: Icon(
              Icons.close_rounded,
              size: 18,
              color: semantic.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _PresetChip extends StatelessWidget {
  const _PresetChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: selected ? semantic.completedSurface : semantic.subtleFill,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? semantic.completedBorder : semantic.border,
          ),
        ),
        child: Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            fontWeight: FontWeight.w700,
            color: selected
                ? semantic.completedForeground
                : semantic.textSecondary,
          ),
        ),
      ),
    );
  }
}
