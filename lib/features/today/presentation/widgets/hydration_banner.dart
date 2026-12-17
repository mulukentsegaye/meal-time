import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meal_time/core/domain/models/hydration_models.dart';
import 'package:meal_time/core/providers/app_providers.dart';
import 'package:meal_time/core/theme/app_colors.dart';
import 'package:meal_time/core/widgets/app_card.dart';
import 'package:meal_time/core/widgets/status_pill.dart';
import 'package:meal_time/features/today/presentation/widgets/today_detail_sheets.dart';

/// Compact glanceable hydration banner with smart 30-min pre-meal buffer status
/// and quick +250ml / +500ml intake buttons.
class HydrationBanner extends ConsumerStatefulWidget {
  const HydrationBanner({super.key});

  @override
  ConsumerState<HydrationBanner> createState() => _HydrationBannerState();
}

class _HydrationBannerState extends ConsumerState<HydrationBanner> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final logsAsync = ref.watch(todayHydrationLogsProvider);
    final windowsAsync = ref.watch(hydrationWindowsProvider);
    final profileAsync = ref.watch(userProfileProvider);
    final bufferStatus = ref.watch(waterBufferStatusProvider);

    final logs = logsAsync.asData?.value ?? const <HydrationLogModel>[];
    final windows =
        windowsAsync.asData?.value ?? const <HydrationWindowModel>[];
    final totalMl = logs.fold<int>(0, (sum, item) => sum + item.amountMl);
    final windowsSum = windows.fold<int>(0, (sum, w) => sum + w.targetMl);
    final goalMl = profileAsync.asData?.value?.dailyWaterGoalMl ??
        (windowsSum > 0 ? windowsSum : 2500);
    final progress = goalMl <= 0 ? 0.0 : (totalMl / goalMl).clamp(0.0, 1.0);

    final theme = Theme.of(context);
    final semantic = context.semanticColors;

    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => showHydrationDetailsSheet(context),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.water_drop_outlined,
                        size: 18,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Hydration',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 16,
                        color: semantic.textSecondary,
                      ),
                      const Spacer(),
                      Flexible(
                        child: StatusPill(
                          label: bufferStatus.pillText,
                          tone: bufferStatus.isHoldWindow
                              ? StatusPillTone.amber
                              : StatusPillTone.emerald,
                          icon: bufferStatus.isHoldWindow
                              ? Icons.schedule_rounded
                              : Icons.check_circle_outline_rounded,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        _formatMl(totalMl),
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      Text(
                        ' / ${_formatMl(goalMl)} ml',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: semantic.textSecondary,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '${(progress * 100).round()}%',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: semantic.completedForeground,
                          fontWeight: FontWeight.w700,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 7,
                      backgroundColor: semantic.border,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        theme.colorScheme.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _QuickWaterButton(
                label: '+250 ml',
                onTap: () {
                  HapticFeedback.lightImpact();
                  ref.read(mealTimeControllerProvider).addWater(250);
                },
              ),
              const SizedBox(width: 8),
              _QuickWaterButton(
                label: '+500 ml',
                onTap: () {
                  HapticFeedback.lightImpact();
                  ref.read(mealTimeControllerProvider).addWater(500);
                },
              ),
              if (logs.isNotEmpty) ...[
                const SizedBox(width: 6),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: 'Undo last water log',
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    ref.read(mealTimeControllerProvider).undoLastWater();
                  },
                  icon: Icon(
                    Icons.undo_rounded,
                    size: 18,
                    color: semantic.textSecondary,
                  ),
                ),
              ],
              const Spacer(),
              TextButton.icon(
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                onPressed: () => setState(() => _expanded = !_expanded),
                icon: Icon(
                  _expanded
                      ? Icons.keyboard_arrow_up_rounded
                      : Icons.keyboard_arrow_down_rounded,
                  size: 18,
                ),
                label: const Text('Windows'),
              ),
            ],
          ),
          AnimatedCrossFade(
            firstChild: const SizedBox.shrink(),
            secondChild: Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Divider(color: semantic.border),
                  const SizedBox(height: 10),
                  Text(
                    'Scheduled Hydration Windows (tap to log target)',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: semantic.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: windows.map((w) {
                      final windowLogged = logs.any((l) => l.windowId == w.id);
                      return InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () {
                          HapticFeedback.lightImpact();
                          ref
                              .read(mealTimeControllerProvider)
                              .addWater(w.targetMl, windowId: w.id);
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: windowLogged
                                ? semantic.completedSurface
                                : semantic.subtleFill,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: windowLogged
                                  ? semantic.completedBorder
                                  : semantic.border,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (windowLogged) ...[
                                Icon(
                                  Icons.check_rounded,
                                  size: 14,
                                  color: semantic.completedForeground,
                                ),
                                const SizedBox(width: 4),
                              ],
                              Text(
                                '${w.label} · ${w.targetMl} ml',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: windowLogged
                                      ? semantic.completedForeground
                                      : theme.colorScheme.onSurface,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
            crossFadeState: _expanded
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            duration: const Duration(milliseconds: 220),
          ),
        ],
      ),
    );
  }

  static String _formatMl(int ml) {
    final s = ml.toString();
    if (s.length <= 3) return s;
    return '${s.substring(0, s.length - 3)},${s.substring(s.length - 3)}';
  }
}

class _QuickWaterButton extends StatelessWidget {
  const _QuickWaterButton({
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: semantic.completedSurface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: semantic.completedBorder),
        ),
        child: Text(
          label,
          style: theme.textTheme.labelMedium?.copyWith(
            color: semantic.completedForeground,
            fontWeight: FontWeight.w700,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ),
    );
  }
}
