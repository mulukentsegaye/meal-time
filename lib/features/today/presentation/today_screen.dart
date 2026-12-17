import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meal_time/core/domain/models/meal_models.dart';
import 'package:meal_time/core/domain/models/progress_models.dart';
import 'package:meal_time/core/domain/models/workout_models.dart';
import 'package:meal_time/core/providers/app_providers.dart';
import 'package:meal_time/core/theme/app_colors.dart';
import 'package:meal_time/core/utils/time_utils.dart';
import 'package:meal_time/core/widgets/app_card.dart';
import 'package:meal_time/features/settings/presentation/settings_screen.dart';
import 'package:meal_time/features/today/presentation/widgets/calorie_ring_card.dart';
import 'package:meal_time/features/today/presentation/widgets/hydration_banner.dart';
import 'package:meal_time/features/today/presentation/widgets/meal_editor_sheet.dart';
import 'package:meal_time/features/today/presentation/widgets/meal_timeline_card.dart';
import 'package:meal_time/features/today/presentation/widgets/permission_onboarding_banner.dart';
import 'package:meal_time/features/today/presentation/widgets/today_detail_sheets.dart';
import 'package:meal_time/features/workout/presentation/workout_session_screen.dart';

class TodayScreen extends ConsumerWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(currentTimeProvider);
    final profileAsync = ref.watch(userProfileProvider);
    final mealsAsync = ref.watch(todayMealLogsProvider);
    final exercisesAsync = ref.watch(workoutExercisesProvider);
    final workoutLogsAsync = ref.watch(todayWorkoutSetLogsProvider);

    final profile = profileAsync.asData?.value;
    final meals = mealsAsync.asData?.value ?? const <DailyMealLogModel>[];
    final exercises =
        exercisesAsync.asData?.value ?? const <WorkoutExerciseModel>[];
    final workoutLogs =
        workoutLogsAsync.asData?.value ?? const <WorkoutSetLogModel>[];

    final consumedCalories = meals
        .where((m) => m.isCompleted)
        .fold<int>(0, (sum, m) => sum + m.calories);
    final completedMealsCount = meals.where((m) => m.isCompleted).length;
    final targetCalories = profile?.activeCalorieTarget ?? 0;
    final phase = profile?.caloriePhase ?? CaloriePhase.week4;

    final workoutDays = profile?.workoutDays ?? TimeUtils.defaultWorkoutDays;
    final isWorkoutDay = TimeUtils.isWorkoutDay(now, workoutDays: workoutDays) &&
        (profile?.workoutEnabled ?? false);
    final totalSets =
        exercises.fold<int>(0, (sum, ex) => sum + ex.targetSets);
    final completedSets =
        workoutLogs.where((l) => l.isCompleted).length.clamp(0, totalSets);

    final theme = Theme.of(context);
    final semantic = context.semanticColors;

    return SafeArea(
      child: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            sliver: SliverToBoxAdapter(
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Today',
                          style: theme.textTheme.headlineMedium,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          TimeUtils.formatHeaderDate(now),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: semantic.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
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
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverList.list(
              children: [
                const PermissionOnboardingBanner(),
                CalorieRingCard(
                  consumedCalories: consumedCalories,
                  targetCalories: targetCalories,
                  completedMeals: completedMealsCount,
                  totalMeals: meals.length,
                  phase: phase,
                  onTap: () => showCalorieBreakdownSheet(context),
                  onPhaseTap: () =>
                      ref.read(selectedTabProvider.notifier).setTab(2),
                ),
                const SizedBox(height: 12),
                const HydrationBanner(),
                if (isWorkoutDay) ...[
                  const SizedBox(height: 12),
                  _WorkoutQuickStartCard(
                    completedSets: completedSets,
                    totalSets: totalSets,
                    exerciseCount: exercises.length,
                    scheduleSummary:
                        TimeUtils.formatWorkoutDaysSummary(workoutDays),
                    onStart: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const WorkoutSessionScreen(),
                        ),
                      );
                    },
                  ),
                ],
                const SizedBox(height: 18),
                Row(
                  children: [
                    Text(
                      'Meal Timeline',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '$completedMealsCount/${meals.length}',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: semantic.textSecondary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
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
                      onPressed: () => showMealEditorSheet(
                        context: context,
                        defaultApplyEveryDay: false,
                        allowScopeSelection: true,
                      ),
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('Add Meal'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (mealsAsync.isLoading && meals.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 32),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (meals.isEmpty)
                  AppCard(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        Text(
                          'No meals scheduled for today',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Tap Add Meal to schedule a meal or snack for today.',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodySmall,
                        ),
                        const SizedBox(height: 12),
                        FilledButton.tonal(
                          onPressed: () => showMealEditorSheet(
                            context: context,
                            defaultApplyEveryDay: false,
                            allowScopeSelection: true,
                          ),
                          child: const Text('Add Meal'),
                        ),
                      ],
                    ),
                  )
                else
                  for (final meal in meals) ...[
                    MealTimelineCard(
                      meal: meal,
                      onToggleComplete: () => ref
                          .read(mealTimeControllerProvider)
                          .toggleMealCompleted(meal),
                      onOpenDetails: () => showMealLogDetailSheet(
                        context,
                        initialMeal: meal,
                      ),
                      onEdit: () => showMealEditorSheet(
                        context: context,
                        existingLog: meal,
                        defaultApplyEveryDay: false,
                        allowScopeSelection: true,
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                const SizedBox(height: 16),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _WorkoutQuickStartCard extends StatelessWidget {
  const _WorkoutQuickStartCard({
    required this.completedSets,
    required this.totalSets,
    required this.exerciseCount,
    required this.scheduleSummary,
    required this.onStart,
  });

  final int completedSets;
  final int totalSets;
  final int exerciseCount;
  final String scheduleSummary;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;
    final allDone = totalSets > 0 && completedSets >= totalSets;

    return AppCard(
      onTap: onStart,
      backgroundColor:
          allDone ? semantic.completedSurface : theme.colorScheme.surface,
      borderColor: allDone ? semantic.completedBorder : semantic.border,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: semantic.completedSurface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: semantic.completedBorder),
            ),
            child: Icon(
              allDone
                  ? Icons.check_rounded
                  : Icons.fitness_center_rounded,
              size: 20,
              color: semantic.completedForeground,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  allDone
                      ? 'Workout Complete'
                      : 'Strength Day ($scheduleSummary)',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$exerciseCount exercises · $completedSets/$totalSets sets logged',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: semantic.textSecondary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          FilledButton.tonal(
            style: FilledButton.styleFrom(
              backgroundColor: semantic.completedSurface,
              foregroundColor: semantic.completedForeground,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            onPressed: onStart,
            child: Text(
              allDone
                  ? 'Review'
                  : (completedSets > 0 ? 'Continue' : 'Start'),
            ),
          ),
        ],
      ),
    );
  }
}
