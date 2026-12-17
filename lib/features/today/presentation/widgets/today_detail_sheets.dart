import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meal_time/core/domain/models/hydration_models.dart';
import 'package:meal_time/core/domain/models/meal_models.dart';
import 'package:meal_time/core/providers/app_providers.dart';
import 'package:meal_time/core/services/notification_service.dart';
import 'package:meal_time/core/theme/app_colors.dart';
import 'package:meal_time/core/utils/time_utils.dart';
import 'package:meal_time/core/widgets/detail_sheet_widgets.dart';
import 'package:meal_time/core/widgets/status_pill.dart';
import 'package:meal_time/features/today/presentation/widgets/meal_editor_sheet.dart';

/// Opens a detailed breakdown of today's calories, phase, and per-meal intake.
Future<void> showCalorieBreakdownSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => const _CalorieBreakdownSheet(),
  );
}

class _CalorieBreakdownSheet extends ConsumerWidget {
  const _CalorieBreakdownSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(userProfileProvider).asData?.value;
    final meals =
        ref.watch(todayMealLogsProvider).asData?.value ?? const <DailyMealLogModel>[];

    final consumed = meals
        .where((m) => m.isCompleted)
        .fold<int>(0, (sum, m) => sum + m.calories);
    final planned = meals.fold<int>(0, (sum, m) => sum + m.calories);
    final target = profile?.activeCalorieTarget ?? planned;
    final phase = profile?.caloriePhase;
    final delta = target - consumed;
    final completedCount = meals.where((m) => m.isCompleted).length;
    final pct = target > 0 ? ((consumed / target) * 100).round() : 0;

    final theme = Theme.of(context);
    final semantic = context.semanticColors;

    return DetailSheetScaffold(
      title: 'Today\'s Calorie Breakdown',
      subtitle: phase != null
          ? '${phase.label} (${phase.subtitle}) · Target ${TimeUtils.formatCount(target)} kcal'
          : 'Target ${TimeUtils.formatCount(target)} kcal',
      bottomAction: OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          side: BorderSide(color: semantic.border),
        ),
        onPressed: () {
          Navigator.of(context).pop();
          ref.read(selectedTabProvider.notifier).setTab(2);
        },
        icon: const Icon(Icons.tune_rounded, size: 18),
        label: const Text('Adjust 30-Day Phase in Progress'),
      ),
      children: [
        Row(
          children: [
            Expanded(
              child: DetailMetricTile(
                label: 'Consumed',
                value: '${TimeUtils.formatCount(consumed)} kcal',
                subtitle: '$pct% of daily goal',
                highlightEmerald: delta <= 0 && target > 0,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: DetailMetricTile(
                label: delta >= 0 ? 'Remaining' : 'Above Target',
                value: '${TimeUtils.formatCount(delta.abs())} kcal',
                subtitle: 'Plan total ${TimeUtils.formatCount(planned)} kcal',
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        DetailSectionLabel(
          'Meals ($completedCount/${meals.length} completed)',
        ),
        const SizedBox(height: 8),
        if (meals.isEmpty)
          DetailSurfaceBox(
            child: Text(
              'No meals scheduled for today yet.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: semantic.textSecondary,
              ),
            ),
          )
        else
          DetailSurfaceBox(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Column(
              children: [
                for (var i = 0; i < meals.length; i++) ...[
                  if (i > 0) Divider(color: semantic.border, height: 14),
                  Builder(
                    builder: (_) {
                      final meal = meals[i];
                      final share = target > 0
                          ? ((meal.calories / target) * 100).round()
                          : 0;
                      return InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: () {
                          Navigator.of(context).pop();
                          showMealLogDetailSheet(context, initialMeal: meal);
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Row(
                            children: [
                              InkWell(
                                borderRadius: BorderRadius.circular(999),
                                onTap: () {
                                  HapticFeedback.lightImpact();
                                  ref
                                      .read(mealTimeControllerProvider)
                                      .toggleMealCompleted(meal);
                                },
                                child: Padding(
                                  padding: const EdgeInsets.all(2),
                                  child: Icon(
                                    meal.isCompleted
                                        ? Icons.check_circle_rounded
                                        : Icons.radio_button_unchecked_rounded,
                                    size: 20,
                                    color: meal.isCompleted
                                        ? theme.colorScheme.primary
                                        : semantic.textSecondary,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      meal.title,
                                      style: theme.textTheme.bodyMedium?.copyWith(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    Text(
                                      meal.isCompleted &&
                                              meal.completedAt != null
                                          ? 'Checked at ${TimeUtils.formatClockTime(meal.completedAt!)}'
                                          : TimeUtils.formatTimeOfDay(
                                              meal.hour,
                                              meal.minute,
                                            ),
                                      style: theme.textTheme.labelSmall?.copyWith(
                                        color: meal.isCompleted
                                            ? semantic.completedForeground
                                            : semantic.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    '${TimeUtils.formatCount(meal.calories)} kcal',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                  if (target > 0)
                                    Text(
                                      '$share% of goal',
                                      style: theme.textTheme.labelSmall?.copyWith(
                                        color: semantic.textSecondary,
                                        fontSize: 10,
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

/// Opens full tracked details for one meal on Today, with complete/edit/delete actions.
Future<void> showMealLogDetailSheet(
  BuildContext context, {
  required DailyMealLogModel initialMeal,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _MealLogDetailSheet(initialMeal: initialMeal),
  );
}

class _MealLogDetailSheet extends ConsumerWidget {
  const _MealLogDetailSheet({required this.initialMeal});

  final DailyMealLogModel initialMeal;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(userProfileProvider).asData?.value;
    final meals = ref.watch(todayMealLogsProvider).asData?.value;
    final meal = meals?.where((m) => m.id == initialMeal.id).firstOrNull ??
        initialMeal;

    final target = profile?.activeCalorieTarget ?? 0;
    final sharePct = target > 0 ? ((meal.calories / target) * 100).round() : 0;
    final scheduledLabel = TimeUtils.formatTimeOfDay(meal.hour, meal.minute);
    final bufferLabel =
        TimeUtils.formatPreMealBufferWindow(meal.hour, meal.minute);

    final theme = Theme.of(context);
    final semantic = context.semanticColors;

    return DetailSheetScaffold(
      title: meal.title,
      subtitle: '$scheduledLabel · ~${TimeUtils.formatCount(meal.calories)} kcal',
      trailing: IconButton(
        tooltip: 'Edit meal',
        onPressed: () {
          final navigator = Navigator.of(context);
          navigator.pop();
          showMealEditorSheet(
            context: navigator.context,
            existingLog: meal,
            defaultApplyEveryDay: false,
            allowScopeSelection: true,
          );
        },
        icon: const Icon(Icons.edit_outlined, size: 20),
      ),
      bottomAction: Row(
        children: [
          Expanded(
            child: FilledButton.icon(
              onPressed: () {
                HapticFeedback.lightImpact();
                ref.read(mealTimeControllerProvider).toggleMealCompleted(meal);
                Navigator.of(context).pop();
              },
              icon: Icon(
                meal.isCompleted
                    ? Icons.undo_rounded
                    : Icons.check_rounded,
                size: 18,
              ),
              label: Text(
                meal.isCompleted ? 'Mark Uncompleted' : 'Mark Completed',
              ),
            ),
          ),
          const SizedBox(width: 10),
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              side: BorderSide(color: semantic.border),
            ),
            onPressed: () {
              final navigator = Navigator.of(context);
              navigator.pop();
              showMealEditorSheet(
                context: navigator.context,
                existingLog: meal,
                defaultApplyEveryDay: false,
                allowScopeSelection: true,
              );
            },
            child: const Text('Edit'),
          ),
        ],
      ),
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            StatusPill(
              label: meal.isCompleted
                  ? (meal.completedAt != null
                      ? 'Completed at ${TimeUtils.formatClockTime(meal.completedAt!)}'
                      : 'Completed')
                  : 'Scheduled for $scheduledLabel',
              tone: meal.isCompleted
                  ? StatusPillTone.emerald
                  : StatusPillTone.neutral,
              icon: meal.isCompleted
                  ? Icons.check_circle_rounded
                  : Icons.schedule_rounded,
            ),
            StatusPill(
              label: meal.isCustomForDay ? 'Today Only' : 'Daily Routine',
              tone: StatusPillTone.neutral,
            ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: DetailMetricTile(
                label: 'Calories',
                value: '${TimeUtils.formatCount(meal.calories)} kcal',
                subtitle: target > 0
                    ? '$sharePct% of ${TimeUtils.formatCount(target)} kcal target'
                    : 'Estimated meal energy',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: DetailMetricTile(
                label: 'Pre-Meal Water Hold',
                value: bufferLabel,
                subtitle: '30-min digestion buffer',
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        const DetailSectionLabel('Food Plan'),
        const SizedBox(height: 8),
        DetailSurfaceBox(
          child: Text(
            meal.description,
            style: theme.textTheme.bodyMedium?.copyWith(height: 1.45),
          ),
        ),
        const SizedBox(height: 14),
        const DetailSectionLabel('Tracking & Alert'),
        const SizedBox(height: 8),
        DetailSurfaceBox(
          child: Column(
            children: [
              Row(
                children: [
                  Icon(
                    meal.reminderEnabled
                        ? Icons.notifications_active_outlined
                        : Icons.notifications_off_outlined,
                    size: 18,
                    color: meal.reminderEnabled
                        ? theme.colorScheme.primary
                        : semantic.textSecondary,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      meal.reminderEnabled
                          ? 'Reminder scheduled for $scheduledLabel'
                          : 'Reminder turned off for this meal',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurface,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
              if (meal.isCompleted && meal.completedAt != null) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(
                      Icons.verified_outlined,
                      size: 18,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Logged as eaten on ${TimeUtils.formatDateWithYear(meal.completedAt!)} at ${TimeUtils.formatClockTime(meal.completedAt!)}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: semantic.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Opens full tracked details for Today's hydration: buffer logic, logged drink
/// history (with individual delete), and scheduled windows.
Future<void> showHydrationDetailsSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => const _HydrationDetailsSheet(),
  );
}

class _HydrationDetailsSheet extends ConsumerWidget {
  const _HydrationDetailsSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final logs =
        ref.watch(todayHydrationLogsProvider).asData?.value ??
            const <HydrationLogModel>[];
    final windows =
        ref.watch(hydrationWindowsProvider).asData?.value ??
            const <HydrationWindowModel>[];
    final meals =
        ref.watch(todayMealLogsProvider).asData?.value ??
            const <DailyMealLogModel>[];
    final profile = ref.watch(userProfileProvider).asData?.value;
    final now = ref.watch(currentTimeProvider);
    final buffer = evaluateWaterBuffer(todayLogs: meals, now: now);

    final totalMl = logs.fold<int>(0, (sum, l) => sum + l.amountMl);
    final windowsSum = windows.fold<int>(0, (sum, w) => sum + w.targetMl);
    final goalMl =
        profile?.dailyWaterGoalMl ?? (windowsSum > 0 ? windowsSum : 2500);
    final remainingMl = math.max(0, goalMl - totalMl);

    final nextMeal = meals
        .where((m) => !m.isCompleted && (m.hour * 60 + m.minute) > (now.hour * 60 + now.minute))
        .firstOrNull;
    final windowById = {for (final w in windows) w.id: w};

    final theme = Theme.of(context);
    final semantic = context.semanticColors;

    return DetailSheetScaffold(
      title: 'Today\'s Hydration',
      subtitle:
          '${TimeUtils.formatCount(totalMl)} / ${TimeUtils.formatCount(goalMl)} ml · ${logs.length} ${logs.length == 1 ? 'log' : 'logs'}',
      bottomAction: Row(
        children: [
          Expanded(
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: semantic.completedBorder),
                backgroundColor: semantic.completedSurface,
                foregroundColor: semantic.completedForeground,
              ),
              onPressed: () {
                HapticFeedback.lightImpact();
                ref.read(mealTimeControllerProvider).addWater(250);
              },
              child: const Text('+250 ml'),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: FilledButton(
              onPressed: () {
                HapticFeedback.lightImpact();
                ref.read(mealTimeControllerProvider).addWater(500);
              },
              child: const Text('+500 ml'),
            ),
          ),
        ],
      ),
      children: [
        Row(
          children: [
            Expanded(
              child: DetailMetricTile(
                label: 'Logged Today',
                value: '${TimeUtils.formatCount(totalMl)} ml',
                subtitle: goalMl > 0
                    ? '${((totalMl / goalMl) * 100).round()}% of daily goal'
                    : null,
                highlightEmerald: remainingMl == 0,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: DetailMetricTile(
                label: 'Remaining',
                value: '${TimeUtils.formatCount(remainingMl)} ml',
                subtitle: '${windows.length} scheduled windows',
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        DetailSurfaceBox(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                buffer.isHoldWindow
                    ? Icons.schedule_rounded
                    : Icons.check_circle_outline_rounded,
                size: 18,
                color: buffer.isHoldWindow
                    ? semantic.warningForeground
                    : semantic.completedForeground,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      buffer.pillText,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      nextMeal != null
                          ? 'Next uncompleted meal: ${nextMeal.title} at ${TimeUtils.formatTimeOfDay(nextMeal.hour, nextMeal.minute)} (hold water ${TimeUtils.formatPreMealBufferWindow(nextMeal.hour, nextMeal.minute)}).'
                          : 'No upcoming uncompleted meals within the next 30 minutes.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: semantic.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        DetailSectionLabel(
          'Logged Drinks Today (${logs.length})',
        ),
        const SizedBox(height: 8),
        if (logs.isEmpty)
          DetailSurfaceBox(
            child: Text(
              'No water entries logged yet today. Tap +250 ml or +500 ml below to start.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: semantic.textSecondary,
              ),
            ),
          )
        else
          DetailSurfaceBox(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            child: Column(
              children: [
                for (var i = 0; i < logs.length; i++) ...[
                  if (i > 0) Divider(color: semantic.border, height: 12),
                  Builder(
                    builder: (_) {
                      final entry = logs[i];
                      final matchedWindow = entry.windowId != null
                          ? windowById[entry.windowId]
                          : null;
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: [
                            Icon(
                              Icons.water_drop_rounded,
                              size: 16,
                              color: theme.colorScheme.primary,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '+${entry.amountMl} ml',
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    matchedWindow != null
                                        ? '${TimeUtils.formatClockTime(entry.loggedAt)} · ${matchedWindow.label}'
                                        : TimeUtils.formatClockTime(
                                            entry.loggedAt,
                                          ),
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: semantic.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: 'Remove water log',
                              visualDensity: VisualDensity.compact,
                              onPressed: () {
                                HapticFeedback.selectionClick();
                                ref
                                    .read(hydrationRepositoryProvider)
                                    .softDeleteLog(entry.id);
                              },
                              icon: Icon(
                                Icons.delete_outline_rounded,
                                size: 18,
                                color: semantic.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}
