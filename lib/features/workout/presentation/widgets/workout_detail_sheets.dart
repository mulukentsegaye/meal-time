import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meal_time/core/domain/models/workout_models.dart';
import 'package:meal_time/core/providers/app_providers.dart';
import 'package:meal_time/core/theme/app_colors.dart';
import 'package:meal_time/core/utils/time_utils.dart';
import 'package:meal_time/core/widgets/detail_sheet_widgets.dart';
import 'package:meal_time/core/widgets/status_pill.dart';
import 'package:meal_time/features/progress/presentation/widgets/day_tracked_details_sheet.dart';
import 'package:meal_time/features/workout/presentation/widgets/exercise_editor_sheet.dart';

/// Opens tracked set logs, form notes, and past workout history for an exercise.
Future<void> showWorkoutExerciseDetailSheet(
  BuildContext context, {
  required WorkoutExerciseModel initialExercise,
  required String dateKey,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _WorkoutExerciseDetailSheet(
      initialExercise: initialExercise,
      dateKey: dateKey,
    ),
  );
}

class _WorkoutExerciseDetailSheet extends ConsumerWidget {
  const _WorkoutExerciseDetailSheet({
    required this.initialExercise,
    required this.dateKey,
  });

  final WorkoutExerciseModel initialExercise;
  final String dateKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final exercises = ref.watch(workoutExercisesProvider).asData?.value ??
        const <WorkoutExerciseModel>[];
    final exercise =
        exercises.where((e) => e.id == initialExercise.id).firstOrNull ??
            initialExercise;
    final todayLogs = ref.watch(dailyWorkoutLogsByDateProvider(dateKey)).asData?.value ??
        const <WorkoutSetLogModel>[];
    final allHistory = ref.watch(exerciseHistoryProvider(exercise.id)).asData?.value ??
        const <WorkoutSetLogModel>[];

    final todayForExercise = todayLogs
        .where((l) => l.exerciseId == exercise.id)
        .toList();
    final todayBySet = {for (final l in todayForExercise) l.setNumber: l};
    final completedToday = List.generate(exercise.targetSets, (i) => i + 1)
        .where((s) => todayBySet[s]?.isCompleted == true)
        .toList();
    final totalRepsToday = completedToday.fold<int>(
      0,
      (sum, s) => sum + (todayBySet[s]?.repsCompleted ?? 0),
    );

    // Group past sessions (excluding today's dateKey) by dateKey descending.
    final pastByDate = <String, List<WorkoutSetLogModel>>{};
    for (final log in allHistory) {
      if (log.dateKey == dateKey) continue;
      pastByDate.putIfAbsent(log.dateKey, () => []).add(log);
    }
    final pastDates = pastByDate.keys.take(8).toList();

    final theme = Theme.of(context);
    final semantic = context.semanticColors;

    return DetailSheetScaffold(
      title: exercise.name,
      subtitle: '${exercise.targetSets} sets × ${exercise.targetReps}',
      trailing: IconButton(
        tooltip: 'Edit exercise',
        onPressed: () {
          final navigator = Navigator.of(context);
          navigator.pop();
          showExerciseEditorSheet(
            context: navigator.context,
            existing: exercise,
          );
        },
        icon: const Icon(Icons.edit_outlined, size: 20),
      ),
      bottomAction: OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          side: BorderSide(color: semantic.border),
        ),
        onPressed: () {
          final navigator = Navigator.of(context);
          navigator.pop();
          showExerciseEditorSheet(
            context: navigator.context,
            existing: exercise,
          );
        },
        icon: const Icon(Icons.edit_outlined, size: 18),
        label: const Text('Edit Exercise'),
      ),
      children: [
        Row(
          children: [
            Expanded(
              child: DetailMetricTile(
                label: 'Sets Today',
                value: '${completedToday.length}/${exercise.targetSets}',
                subtitle: totalRepsToday > 0
                    ? '$totalRepsToday total reps logged'
                    : 'Tap sets below to check off',
                highlightEmerald: completedToday.length == exercise.targetSets &&
                    exercise.targetSets > 0,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: DetailMetricTile(
                label: 'Past Sessions',
                value: '${pastByDate.length}',
                subtitle: pastDates.isEmpty
                    ? 'First logged day'
                    : 'Last: ${TimeUtils.formatShortDate(TimeUtils.fromDateKey(pastDates.first))}',
              ),
            ),
          ],
        ),
        if (exercise.notes.trim().isNotEmpty) ...[
          const SizedBox(height: 14),
          const DetailSectionLabel('Form Cue & Notes'),
          const SizedBox(height: 8),
          DetailSurfaceBox(
            child: Text(
              exercise.notes,
              style: theme.textTheme.bodyMedium?.copyWith(height: 1.4),
            ),
          ),
        ],
        const SizedBox(height: 14),
        const DetailSectionLabel('Today\'s Set Log'),
        const SizedBox(height: 8),
        DetailSurfaceBox(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Column(
            children: [
              for (var s = 1; s <= exercise.targetSets; s++) ...[
                if (s > 1) Divider(color: semantic.border, height: 12),
                Builder(
                  builder: (_) {
                    final log = todayBySet[s];
                    final done = log?.isCompleted ?? false;
                    return InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: () {
                        HapticFeedback.lightImpact();
                        ref.read(workoutRepositoryProvider).toggleSetLog(
                              dateKey: dateKey,
                              exerciseId: exercise.id,
                              setNumber: s,
                              defaultReps: exercise.suggestedRepsCount,
                            );
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          children: [
                            Icon(
                              done
                                  ? Icons.check_circle_rounded
                                  : Icons.radio_button_unchecked_rounded,
                              size: 18,
                              color: done
                                  ? theme.colorScheme.primary
                                  : semantic.textSecondary,
                            ),
                            const SizedBox(width: 10),
                            Text(
                              'Set $s',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const Spacer(),
                            Text(
                              done
                                  ? '${log?.repsCompleted ?? exercise.suggestedRepsCount} reps'
                                      '${log?.completedAt != null ? ' · ${TimeUtils.formatClockTime(log!.completedAt!)}' : ''}'
                                  : 'Target ${exercise.targetReps}',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: done
                                    ? semantic.completedForeground
                                    : semantic.textSecondary,
                                fontWeight: FontWeight.w600,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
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
        const SizedBox(height: 16),
        const DetailSectionLabel('Previous Training Days'),
        const SizedBox(height: 8),
        if (pastDates.isEmpty)
          DetailSurfaceBox(
            child: Text(
              'Complete sets on training days to build your history for this exercise.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: semantic.textSecondary,
              ),
            ),
          )
        else
          for (final dKey in pastDates) ...[
            Builder(
              builder: (_) {
                final sessionLogs = pastByDate[dKey]!;
                final date = TimeUtils.fromDateKey(dKey);
                final repsList = sessionLogs
                    .map((l) => l.repsCompleted?.toString() ?? '✓')
                    .join(' · ');
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: DetailSurfaceBox(
                    onTap: () {
                      final navigator = Navigator.of(context);
                      navigator.pop();
                      showDayTrackedDetailsSheet(
                        navigator.context,
                        initialDate: date,
                      );
                    },
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                TimeUtils.formatFullDate(date),
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                '${sessionLogs.length} sets · Reps: $repsList',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: semantic.textSecondary,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.chevron_right_rounded,
                          size: 18,
                          color: semantic.textSecondary,
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
      ],
    );
  }
}

/// Opens a history sheet summarizing all past training dates & set counts.
Future<void> showWorkoutHistorySheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => const _WorkoutHistorySheet(),
  );
}

class _WorkoutHistorySheet extends ConsumerWidget {
  const _WorkoutHistorySheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final allLogs =
        ref.watch(completedWorkoutHistoryProvider).asData?.value ??
            const <WorkoutSetLogModel>[];
    final exercises = ref.watch(workoutExercisesProvider).asData?.value ??
        const <WorkoutExerciseModel>[];
    final exerciseNames = {for (final e in exercises) e.id: e.name};

    final byDate = <String, List<WorkoutSetLogModel>>{};
    for (final log in allLogs) {
      byDate.putIfAbsent(log.dateKey, () => []).add(log);
    }
    final dateKeys = byDate.keys.toList();

    final theme = Theme.of(context);
    final semantic = context.semanticColors;

    return DetailSheetScaffold(
      title: 'Workout History',
      subtitle:
          '${dateKeys.length} tracked ${dateKeys.length == 1 ? 'session' : 'sessions'} · tap any day for details',
      children: [
        if (dateKeys.isEmpty)
          DetailSurfaceBox(
            child: Text(
              'No completed workout sets logged yet.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: semantic.textSecondary,
              ),
            ),
          )
        else
          for (final dKey in dateKeys) ...[
            Builder(
              builder: (_) {
                final session = byDate[dKey]!;
                final date = TimeUtils.fromDateKey(dKey);
                final uniqueExIds =
                    session.map((l) => l.exerciseId).toSet().toList();
                final totalReps = session.fold<int>(
                  0,
                  (sum, l) => sum + (l.repsCompleted ?? 0),
                );
                final previewNames = uniqueExIds
                    .map((id) => exerciseNames[id] ?? 'Exercise')
                    .take(3)
                    .join(', ');

                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: DetailSurfaceBox(
                    onTap: () {
                      final navigator = Navigator.of(context);
                      navigator.pop();
                      showDayTrackedDetailsSheet(
                        navigator.context,
                        initialDate: date,
                      );
                    },
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    TimeUtils.formatFullDate(date),
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  StatusPill(
                                    label: '${session.length} sets',
                                    tone: StatusPillTone.emerald,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 3),
                              Text(
                                totalReps > 0
                                    ? '$previewNames · $totalReps total reps'
                                    : previewNames,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: semantic.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Icon(
                          Icons.chevron_right_rounded,
                          size: 18,
                          color: semantic.textSecondary,
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
      ],
    );
  }
}
