import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meal_time/core/domain/models/workout_models.dart';
import 'package:meal_time/core/providers/app_providers.dart';
import 'package:meal_time/core/theme/app_colors.dart';
import 'package:meal_time/core/widgets/app_card.dart';
import 'package:meal_time/core/widgets/rest_timer_pill.dart';
import 'package:meal_time/features/workout/presentation/widgets/exercise_editor_sheet.dart';
import 'package:meal_time/features/workout/presentation/widgets/workout_detail_sheets.dart';
import 'package:meal_time/features/workout/presentation/widgets/workout_exercise_card.dart';

/// Focused Mon/Wed/Fri workout session screen launched from Today's quick-start card.
class WorkoutSessionScreen extends ConsumerWidget {
  const WorkoutSessionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final exercisesAsync = ref.watch(workoutExercisesProvider);
    final logsAsync = ref.watch(todayWorkoutSetLogsProvider);
    final dateKey = ref.watch(todayDateKeyProvider);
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
      return sum +
          exLogs
              .where((l) => l.isCompleted && l.setNumber <= ex.targetSets)
              .length;
    });

    final theme = Theme.of(context);
    final semantic = context.semanticColors;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Today\'s Workout'),
        actions: [
          IconButton(
            tooltip: 'Workout history',
            onPressed: () => showWorkoutHistorySheet(context),
            icon: const Icon(Icons.history_rounded),
          ),
          IconButton(
            tooltip: 'Rest timer',
            onPressed: () => ref.read(restTimerProvider.notifier).open(),
            icon: const Icon(Icons.timer_outlined),
          ),
          IconButton(
            tooltip: 'Add exercise',
            onPressed: () => showExerciseEditorSheet(context: context),
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
      body: Stack(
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
                          'Beginner Strength Session',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          '$completedSets / $totalSets sets',
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.w700,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: totalSets == 0
                            ? 0
                            : (completedSets / totalSets).clamp(0.0, 1.0),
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
              const SizedBox(height: 14),
              for (final ex in exercises) ...[
                WorkoutExerciseCard(
                  exercise: ex,
                  setLogs: logsByExercise[ex.id] ?? const [],
                  dateKey: dateKey,
                  onInspect: () => showWorkoutExerciseDetailSheet(
                    context,
                    initialExercise: ex,
                    dateKey: dateKey,
                  ),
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
            bottom: 20,
            child: Center(child: RestTimerPill()),
          ),
        ],
      ),
    );
  }
}
