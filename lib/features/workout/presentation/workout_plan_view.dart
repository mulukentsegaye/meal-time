import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meal_time/core/domain/models/workout_models.dart';
import 'package:meal_time/core/providers/app_providers.dart';
import 'package:meal_time/core/theme/app_colors.dart';
import 'package:meal_time/core/widgets/app_card.dart';
import 'package:meal_time/core/widgets/rest_timer_pill.dart';
import 'package:meal_time/core/widgets/status_pill.dart';
import 'package:meal_time/features/workout/presentation/widgets/exercise_editor_sheet.dart';
import 'package:meal_time/features/workout/presentation/widgets/workout_exercise_card.dart';

/// Embedded Mon / Wed / Fri home-workout routine view inside the Routine tab.
class WorkoutPlanView extends ConsumerWidget {
  const WorkoutPlanView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final exercisesAsync = ref.watch(workoutExercisesProvider);
    final logsAsync = ref.watch(todayWorkoutSetLogsProvider);
    final dateKey = ref.watch(todayDateKeyProvider);
    final now = ref.watch(currentTimeProvider);
    final timerVisible = ref.watch(restTimerProvider).isVisible;

    final exercises =
        exercisesAsync.asData?.value ?? const <WorkoutExerciseModel>[];
    final logs = logsAsync.asData?.value ?? const <WorkoutSetLogModel>[];

    final logsByExercise = <String, List<WorkoutSetLogModel>>{};
    for (final log in logs) {
      logsByExercise.putIfAbsent(log.exerciseId, () => []).add(log);
    }

    final totalSets =
        exercises.fold<int>(0, (sum, ex) => sum + ex.targetSets);
    final completedSets = exercises.fold<int>(0, (sum, ex) {
      final exLogs = logsByExercise[ex.id] ?? const [];
      final doneForEx =
          exLogs.where((l) => l.isCompleted && l.setNumber <= ex.targetSets).length;
      return sum + doneForEx;
    });

    final theme = Theme.of(context);
    final semantic = context.semanticColors;

    return Stack(
      children: [
        ListView(
          padding: EdgeInsets.fromLTRB(
            16,
            8,
            16,
            timerVisible ? 96 : 28,
          ),
          children: [
            AppCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        'Mon / Wed / Fri Routine',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const Spacer(),
                      StatusPill(
                        label: '$completedSets/$totalSets sets',
                        tone: completedSets > 0 && completedSets == totalSets
                            ? StatusPillTone.emerald
                            : StatusPillTone.neutral,
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Bodyweight + loaded backpack strength. Tap any set to check it off, or tap the tune icon to log reps.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: semantic.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _DayBadge(
                        label: 'Mon',
                        isActive: now.weekday == DateTime.monday,
                      ),
                      const SizedBox(width: 6),
                      _DayBadge(
                        label: 'Wed',
                        isActive: now.weekday == DateTime.wednesday,
                      ),
                      const SizedBox(width: 6),
                      _DayBadge(
                        label: 'Fri',
                        isActive: now.weekday == DateTime.friday,
                      ),
                      const Spacer(),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          side: BorderSide(color: semantic.border),
                        ),
                        onPressed: () =>
                            ref.read(restTimerProvider.notifier).open(),
                        icon: const Icon(Icons.timer_outlined, size: 16),
                        label: const Text('Rest Timer'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Text(
                  'Exercises (${exercises.length})',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: semantic.textSecondary,
                  ),
                ),
                const Spacer(),
                TextButton.icon(
                  onPressed: () => showExerciseEditorSheet(context: context),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Add Exercise'),
                ),
              ],
            ),
            const SizedBox(height: 6),
            if (exercises.isEmpty)
              AppCard(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Text(
                      'No workout exercises yet',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Load our beginner bodyweight & backpack starter routine or add your own exercises.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: semantic.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      alignment: WrapAlignment.center,
                      children: [
                        FilledButton.tonal(
                          onPressed: () => ref
                              .read(mealTimeControllerProvider)
                              .enableBeginnerWorkout(),
                          child: const Text('Load Starter Routine'),
                        ),
                        OutlinedButton(
                          onPressed: () =>
                              showExerciseEditorSheet(context: context),
                          child: const Text('Add Custom'),
                        ),
                      ],
                    ),
                  ],
                ),
              )
            else
              for (final ex in exercises) ...[
                WorkoutExerciseCard(
                  exercise: ex,
                  setLogs: logsByExercise[ex.id] ?? const [],
                  dateKey: dateKey,
                  onEdit: () =>
                      showExerciseEditorSheet(context: context, existing: ex),
                ),
                const SizedBox(height: 10),
              ],
          ],
        ),
        const Positioned(
          left: 16,
          right: 16,
          bottom: 14,
          child: Center(child: RestTimerPill()),
        ),
      ],
    );
  }
}

class _DayBadge extends StatelessWidget {
  const _DayBadge({required this.label, required this.isActive});

  final String label;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: isActive ? semantic.completedSurface : semantic.subtleFill,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: isActive ? semantic.completedBorder : semantic.border,
        ),
      ),
      child: Text(
        label,
        style: theme.textTheme.labelSmall?.copyWith(
          fontWeight: FontWeight.w700,
          color: isActive
              ? semantic.completedForeground
              : semantic.textSecondary,
        ),
      ),
    );
  }
}
