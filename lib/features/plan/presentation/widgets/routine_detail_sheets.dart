import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meal_time/core/domain/models/hydration_models.dart';
import 'package:meal_time/core/domain/models/meal_models.dart';
import 'package:meal_time/core/providers/app_providers.dart';
import 'package:meal_time/core/theme/app_colors.dart';
import 'package:meal_time/core/utils/time_utils.dart';
import 'package:meal_time/core/widgets/detail_sheet_widgets.dart';
import 'package:meal_time/core/widgets/status_pill.dart';
import 'package:meal_time/features/today/presentation/widgets/meal_editor_sheet.dart';

/// Opens tracked details and recent completion history for a recurring meal template.
Future<void> showMealTemplateDetailSheet(
  BuildContext context, {
  required MealTemplateModel initialTemplate,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _MealTemplateDetailSheet(initialTemplate: initialTemplate),
  );
}

class _MealTemplateDetailSheet extends ConsumerWidget {
  const _MealTemplateDetailSheet({required this.initialTemplate});

  final MealTemplateModel initialTemplate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final templates = ref.watch(mealTemplatesProvider).asData?.value ??
        const <MealTemplateModel>[];
    final tpl =
        templates.where((t) => t.id == initialTemplate.id).firstOrNull ??
            initialTemplate;
    final history =
        ref.watch(mealTemplateLogsProvider(tpl.id)).asData?.value ??
            const <DailyMealLogModel>[];

    final planTotal = templates.fold<int>(0, (sum, t) => sum + t.calories);
    final sharePct = planTotal > 0 ? ((tpl.calories / planTotal) * 100).round() : 0;
    final scheduledTime = TimeUtils.formatTimeOfDay(tpl.hour, tpl.minute);
    final bufferWindow = TimeUtils.formatPreMealBufferWindow(tpl.hour, tpl.minute);

    final recentLogs = history.take(7).toList();
    final completedDays = recentLogs.where((l) => l.isCompleted).length;

    final theme = Theme.of(context);
    final semantic = context.semanticColors;

    return DetailSheetScaffold(
      title: tpl.title,
      subtitle: 'Recurring daily meal · $scheduledTime',
      trailing: IconButton(
        tooltip: 'Edit template',
        onPressed: () {
          final navigator = Navigator.of(context);
          navigator.pop();
          showMealEditorSheet(
            context: navigator.context,
            existingTemplate: tpl,
            defaultApplyEveryDay: true,
            allowScopeSelection: false,
          );
        },
        icon: const Icon(Icons.edit_outlined, size: 20),
      ),
      bottomAction: FilledButton.icon(
        onPressed: () {
          final navigator = Navigator.of(context);
          navigator.pop();
          showMealEditorSheet(
            context: navigator.context,
            existingTemplate: tpl,
            defaultApplyEveryDay: true,
            allowScopeSelection: false,
          );
        },
        icon: const Icon(Icons.edit_outlined, size: 18),
        label: const Text('Edit Meal Template'),
      ),
      children: [
        Row(
          children: [
            Expanded(
              child: DetailMetricTile(
                label: 'Target Calories',
                value: '~${TimeUtils.formatCount(tpl.calories)} kcal',
                subtitle: planTotal > 0
                    ? '$sharePct% of daily meal plan'
                    : 'Recurring daily target',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: DetailMetricTile(
                label: 'Pre-Meal Buffer',
                value: bufferWindow,
                subtitle: 'Hold water 30 min prior',
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        const DetailSectionLabel('Food Plan'),
        const SizedBox(height: 8),
        DetailSurfaceBox(
          child: Text(
            tpl.description,
            style: theme.textTheme.bodyMedium?.copyWith(height: 1.45),
          ),
        ),
        const SizedBox(height: 14),
        const DetailSectionLabel('Daily Reminder'),
        const SizedBox(height: 8),
        DetailSurfaceBox(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          child: SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            value: tpl.reminderEnabled,
            onChanged: (value) {
              HapticFeedback.selectionClick();
              ref
                  .read(mealTimeControllerProvider)
                  .toggleTemplateReminder(tpl, value);
            },
            title: Text(
              tpl.reminderEnabled
                  ? 'Repeating alert at $scheduledTime'
                  : 'Alert muted',
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            subtitle: Text(
              'Reschedules automatically when time changes',
              style: theme.textTheme.bodySmall,
            ),
          ),
        ),
        const SizedBox(height: 14),
        DetailSectionLabel(
          'Recent Tracked Days',
          trailing: recentLogs.isNotEmpty
              ? Text(
                  '$completedDays/${recentLogs.length} completed',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: semantic.completedForeground,
                    fontWeight: FontWeight.w700,
                  ),
                )
              : null,
        ),
        const SizedBox(height: 8),
        if (recentLogs.isEmpty)
          DetailSurfaceBox(
            child: Text(
              'No daily logs recorded for this meal yet.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: semantic.textSecondary,
              ),
            ),
          )
        else
          DetailSurfaceBox(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Column(
              children: [
                for (var i = 0; i < recentLogs.length; i++) ...[
                  if (i > 0) Divider(color: semantic.border, height: 12),
                  Builder(
                    builder: (_) {
                      final log = recentLogs[i];
                      final date = TimeUtils.fromDateKey(log.dateKey);
                      return Row(
                        children: [
                          Icon(
                            log.isCompleted
                                ? Icons.check_circle_rounded
                                : Icons.radio_button_unchecked_rounded,
                            size: 16,
                            color: log.isCompleted
                                ? theme.colorScheme.primary
                                : semantic.textSecondary,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              TimeUtils.formatFullDate(date),
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurface,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          Text(
                            log.isCompleted && log.completedAt != null
                                ? TimeUtils.formatClockTime(log.completedAt!)
                                : (log.isCompleted ? 'Done' : 'Missed'),
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: log.isCompleted
                                  ? semantic.completedForeground
                                  : semantic.textSecondary,
                            ),
                          ),
                        ],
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

/// Opens tracked details for a hydration window and today's intake against it.
Future<void> showHydrationWindowDetailSheet(
  BuildContext context, {
  required HydrationWindowModel initialWindow,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) =>
        _HydrationWindowDetailSheet(initialWindow: initialWindow),
  );
}

class _HydrationWindowDetailSheet extends ConsumerWidget {
  const _HydrationWindowDetailSheet({required this.initialWindow});

  final HydrationWindowModel initialWindow;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final windows = ref.watch(hydrationWindowsProvider).asData?.value ??
        const <HydrationWindowModel>[];
    final window =
        windows.where((w) => w.id == initialWindow.id).firstOrNull ??
            initialWindow;
    final todayLogs = ref.watch(todayHydrationLogsProvider).asData?.value ??
        const <HydrationLogModel>[];
    final profile = ref.watch(userProfileProvider).asData?.value;

    final waterGoal = profile?.dailyWaterGoalMl ?? 2500;
    final sharePct =
        waterGoal > 0 ? ((window.targetMl / waterGoal) * 100).round() : 0;
    final windowLogs =
        todayLogs.where((l) => l.windowId == window.id).toList();
    final loggedForWindow =
        windowLogs.fold<int>(0, (sum, l) => sum + l.amountMl);
    final masterEnabled = profile?.waterRemindersEnabled ?? false;

    final startText =
        TimeUtils.formatTimeOfDay(window.startHour, window.startMinute);
    final endText = TimeUtils.formatTimeOfDay(window.endHour, window.endMinute);

    final theme = Theme.of(context);

    return DetailSheetScaffold(
      title: window.label,
      subtitle: 'Safe hydration window · $startText – $endText',
      bottomAction: FilledButton.icon(
        onPressed: () {
          HapticFeedback.lightImpact();
          ref
              .read(mealTimeControllerProvider)
              .addWater(window.targetMl, windowId: window.id);
          Navigator.of(context).pop();
        },
        icon: const Icon(Icons.water_drop_rounded, size: 18),
        label: Text('Log ${window.targetMl} ml for Window'),
      ),
      children: [
        Row(
          children: [
            Expanded(
              child: DetailMetricTile(
                label: 'Window Target',
                value: '${window.targetMl} ml',
                subtitle: '$sharePct% of ${TimeUtils.formatCount(waterGoal)} ml goal',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: DetailMetricTile(
                label: 'Logged Today',
                value: '$loggedForWindow ml',
                subtitle: loggedForWindow >= window.targetMl
                    ? 'Window target reached'
                    : '${window.targetMl - loggedForWindow} ml remaining',
                highlightEmerald: loggedForWindow >= window.targetMl,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        const DetailSectionLabel('Window Reminder'),
        const SizedBox(height: 8),
        DetailSurfaceBox(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          child: SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            value: masterEnabled && window.reminderEnabled,
            onChanged: masterEnabled
                ? (value) {
                    HapticFeedback.selectionClick();
                    ref
                        .read(mealTimeControllerProvider)
                        .toggleHydrationWindowReminder(window, value);
                  }
                : null,
            title: Text(
              masterEnabled
                  ? (window.reminderEnabled
                      ? 'Alert at $startText'
                      : 'Window alert off')
                  : 'Water reminders turned off globally',
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            subtitle: Text(
              masterEnabled
                  ? 'Scheduled outside your 30-min pre-meal buffer'
                  : 'Turn on Hydration Windows toggle above to enable alerts',
              style: theme.textTheme.bodySmall,
            ),
          ),
        ),
        if (windowLogs.isNotEmpty) ...[
          const SizedBox(height: 14),
          const DetailSectionLabel('Entries Logged in This Window Today'),
          const SizedBox(height: 8),
          DetailSurfaceBox(
            child: Wrap(
              spacing: 8,
              runSpacing: 6,
              children: windowLogs.map((log) {
                return StatusPill(
                  label:
                      '+${log.amountMl} ml · ${TimeUtils.formatClockTime(log.loggedAt)}',
                  tone: StatusPillTone.emerald,
                );
              }).toList(),
            ),
          ),
        ],
      ],
    );
  }
}
