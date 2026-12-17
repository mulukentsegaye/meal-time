import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meal_time/core/domain/models/hydration_models.dart';
import 'package:meal_time/core/domain/models/meal_models.dart';
import 'package:meal_time/core/providers/app_providers.dart';
import 'package:meal_time/core/theme/app_colors.dart';
import 'package:meal_time/core/utils/time_utils.dart';
import 'package:meal_time/core/widgets/app_card.dart';
import 'package:meal_time/core/widgets/status_pill.dart';
import 'package:meal_time/features/plan/presentation/widgets/routine_detail_sheets.dart';
import 'package:meal_time/features/settings/presentation/settings_screen.dart';
import 'package:meal_time/features/today/presentation/widgets/meal_editor_sheet.dart';
import 'package:meal_time/features/workout/presentation/workout_plan_view.dart';

class RoutineScreen extends ConsumerWidget {
  const RoutineScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final subTab = ref.watch(routineSubTabProvider);
    final theme = Theme.of(context);

    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
            child: Row(
              children: [
                Text('Routine', style: theme.textTheme.headlineMedium),
                const Spacer(),
                IconButton(
                  tooltip: 'Settings',
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const SettingsScreen(),
                      ),
                    );
                  },
                  icon: const Icon(Icons.settings_outlined),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SizedBox(
              width: double.infinity,
              child: SegmentedButton<int>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment<int>(
                    value: 0,
                    icon: Icon(Icons.restaurant_menu_rounded, size: 17),
                    label: Text('Daily Meals'),
                  ),
                  ButtonSegment<int>(
                    value: 1,
                    icon: Icon(Icons.fitness_center_rounded, size: 17),
                    label: Text('Workout'),
                  ),
                ],
                selected: {subTab},
                onSelectionChanged: (selection) {
                  ref
                      .read(routineSubTabProvider.notifier)
                      .setSubTab(selection.first);
                },
              ),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: subTab == 0
                ? const _MealAndWaterPlanView()
                : const WorkoutPlanView(),
          ),
        ],
      ),
    );
  }
}

class _MealAndWaterPlanView extends ConsumerWidget {
  const _MealAndWaterPlanView();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final templatesAsync = ref.watch(mealTemplatesProvider);
    final windowsAsync = ref.watch(hydrationWindowsProvider);
    final profileAsync = ref.watch(userProfileProvider);

    final templates =
        templatesAsync.asData?.value ?? const <MealTemplateModel>[];
    final windows =
        windowsAsync.asData?.value ?? const <HydrationWindowModel>[];
    final waterRemindersEnabled =
        profileAsync.asData?.value?.waterRemindersEnabled ?? false;

    final totalTemplateCalories =
        templates.fold<int>(0, (sum, item) => sum + item.calories);
    final totalWaterMl =
        windows.fold<int>(0, (sum, item) => sum + item.targetMl);

    final theme = Theme.of(context);
    final semantic = context.semanticColors;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Default Meal Schedule',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    '${templates.length} meals · ~$totalTemplateCalories kcal/day',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: semantic.textSecondary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            FilledButton.tonalIcon(
              style: FilledButton.styleFrom(
                backgroundColor: semantic.completedSurface,
                foregroundColor: semantic.completedForeground,
              ),
              onPressed: () => showMealEditorSheet(
                context: context,
                defaultApplyEveryDay: true,
                allowScopeSelection: false,
              ),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Add Meal'),
            ),
          ],
        ),
        const SizedBox(height: 10),
        for (final tpl in templates) ...[
          AppCard(
            onTap: () => showMealTemplateDetailSheet(
              context,
              initialTemplate: tpl,
            ),
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      TimeUtils.formatTimeOfDay(tpl.hour, tpl.minute),
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(width: 8),
                    StatusPill(
                      label: '~${tpl.calories} kcal',
                      tone: StatusPillTone.neutral,
                    ),
                    const Spacer(),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: tpl.reminderEnabled
                          ? 'Disable reminder'
                          : 'Enable reminder',
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        ref
                            .read(mealTimeControllerProvider)
                            .toggleTemplateReminder(tpl, !tpl.reminderEnabled);
                      },
                      icon: Icon(
                        tpl.reminderEnabled
                            ? Icons.notifications_active_outlined
                            : Icons.notifications_off_outlined,
                        size: 19,
                        color: tpl.reminderEnabled
                            ? theme.colorScheme.primary
                            : semantic.textSecondary,
                      ),
                    ),
                    TextButton(
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      onPressed: () => showMealEditorSheet(
                        context: context,
                        existingTemplate: tpl,
                        defaultApplyEveryDay: true,
                        allowScopeSelection: false,
                      ),
                      child: const Text('Edit'),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  tpl.title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  tpl.description,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: semantic.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
        ],
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Hydration Windows',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    '${windows.length} windows · $totalWaterMl ml/day (outside 30-min meal buffer)',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: semantic.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Switch.adaptive(
              value: waterRemindersEnabled,
              onChanged: (value) {
                HapticFeedback.selectionClick();
                ref
                    .read(mealTimeControllerProvider)
                    .toggleWaterReminders(value);
              },
            ),
          ],
        ),
        const SizedBox(height: 8),
        AppCard(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            children: [
              for (var i = 0; i < windows.length; i++) ...[
                if (i > 0) Divider(color: semantic.border),
                ListTile(
                  dense: true,
                  onTap: () => showHydrationWindowDetailSheet(
                    context,
                    initialWindow: windows[i],
                  ),
                  leading: Icon(
                    Icons.water_drop_outlined,
                    size: 18,
                    color: theme.colorScheme.primary,
                  ),
                  title: Text(
                    windows[i].label,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  subtitle: Text(
                    '${windows[i].targetMl} ml target',
                    style: theme.textTheme.bodySmall,
                  ),
                  trailing: Switch.adaptive(
                    value: waterRemindersEnabled && windows[i].reminderEnabled,
                    onChanged: waterRemindersEnabled
                        ? (value) {
                            ref
                                .read(mealTimeControllerProvider)
                                .toggleHydrationWindowReminder(
                                  windows[i],
                                  value,
                                );
                          }
                        : null,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
