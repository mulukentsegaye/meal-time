import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meal_time/core/domain/models/workout_models.dart';
import 'package:meal_time/core/providers/app_providers.dart';
import 'package:meal_time/core/theme/app_colors.dart';
import 'package:meal_time/core/widgets/app_card.dart';

/// Exercise card with interactive set check-offs, rep logging, edit trigger,
/// and tap-for-details history inspection.
class WorkoutExerciseCard extends ConsumerWidget {
  const WorkoutExerciseCard({
    super.key,
    required this.exercise,
    required this.setLogs,
    required this.dateKey,
    required this.onEdit,
    this.onInspect,
  });

  final WorkoutExerciseModel exercise;
  final List<WorkoutSetLogModel> setLogs;
  final String dateKey;
  final VoidCallback onEdit;
  final VoidCallback? onInspect;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;

    final bySetNumber = <int, WorkoutSetLogModel>{
      for (final log in setLogs) log.setNumber: log,
    };
    final completedSets = List.generate(exercise.targetSets, (i) => i + 1)
        .where((setNum) => bySetNumber[setNum]?.isCompleted == true)
        .length;
    final allDone =
        exercise.targetSets > 0 && completedSets == exercise.targetSets;

    return AppCard(
      backgroundColor:
          allDone ? semantic.completedSurface : theme.colorScheme.surface,
      borderColor: allDone ? semantic.completedBorder : semantic.border,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: onInspect,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            exercise.name,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${exercise.targetSets} sets × ${exercise.targetReps}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: allDone
                                  ? semantic.completedForeground
                                  : theme.colorScheme.primary,
                              fontWeight: FontWeight.w600,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '$completedSets/${exercise.targetSets}',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: allDone
                            ? semantic.completedForeground
                            : semantic.textSecondary,
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(width: 4),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 32,
                        minHeight: 32,
                      ),
                      tooltip: 'Edit exercise',
                      onPressed: onEdit,
                      icon: Icon(
                        Icons.edit_outlined,
                        size: 18,
                        color: semantic.textSecondary,
                      ),
                    ),
                  ],
                ),
                if (exercise.notes.trim().isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    exercise.notes,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: semantic.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: List.generate(exercise.targetSets, (index) {
              final setNum = index + 1;
              final log = bySetNumber[setNum];
              final isDone = log?.isCompleted ?? false;
              final reps = log?.repsCompleted;

              return _SetChip(
                setNumber: setNum,
                isCompleted: isDone,
                repsCompleted: reps,
                onTap: () async {
                  HapticFeedback.lightImpact();
                  await ref.read(workoutRepositoryProvider).toggleSetLog(
                        dateKey: dateKey,
                        exerciseId: exercise.id,
                        setNumber: setNum,
                        defaultReps: exercise.suggestedRepsCount,
                      );
                  if (!isDone) {
                    ref.read(restTimerProvider.notifier).showAndStart();
                  }
                },
                onLogReps: () => _showRepLogDialog(
                  context: context,
                  ref: ref,
                  setNumber: setNum,
                  initialReps: reps ?? exercise.suggestedRepsCount,
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  Future<void> _showRepLogDialog({
    required BuildContext context,
    required WidgetRef ref,
    required int setNumber,
    required int initialReps,
  }) async {
    var currentReps = initialReps;
    final confirmed = await showDialog<int>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) {
          final theme = Theme.of(ctx);
          return AlertDialog(
            title: Text('${exercise.name} · Set $setNumber'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Target: ${exercise.targetReps}',
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton.outlined(
                      onPressed: currentReps > 1
                          ? () => setState(() => currentReps--)
                          : null,
                      icon: const Icon(Icons.remove_rounded),
                    ),
                    const SizedBox(width: 20),
                    Text(
                      '$currentReps reps',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(width: 20),
                    IconButton.outlined(
                      onPressed: currentReps < 50
                          ? () => setState(() => currentReps++)
                          : null,
                      icon: const Icon(Icons.add_rounded),
                    ),
                  ],
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(null),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(ctx).pop(currentReps),
                child: const Text('Save Reps'),
              ),
            ],
          );
        },
      ),
    );

    if (confirmed != null) {
      await ref.read(workoutRepositoryProvider).updateSetReps(
            dateKey: dateKey,
            exerciseId: exercise.id,
            setNumber: setNumber,
            repsCompleted: confirmed,
          );
    }
  }
}

class _SetChip extends StatelessWidget {
  const _SetChip({
    required this.setNumber,
    required this.isCompleted,
    required this.repsCompleted,
    required this.onTap,
    required this.onLogReps,
  });

  final int setNumber;
  final bool isCompleted;
  final int? repsCompleted;
  final VoidCallback onTap;
  final VoidCallback onLogReps;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;

    return Container(
      decoration: BoxDecoration(
        color: isCompleted
            ? theme.colorScheme.primary
            : semantic.subtleFill,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isCompleted ? theme.colorScheme.primary : semantic.border,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: onTap,
            onLongPress: onLogReps,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    isCompleted
                        ? Icons.check_circle_rounded
                        : Icons.radio_button_unchecked_rounded,
                    size: 15,
                    color: isCompleted
                        ? theme.colorScheme.onPrimary
                        : semantic.textSecondary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    isCompleted && repsCompleted != null
                        ? 'S$setNumber · $repsCompleted'
                        : 'Set $setNumber',
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                      color: isCompleted
                          ? theme.colorScheme.onPrimary
                          : theme.colorScheme.onSurface,
                    ),
                  ),
                ],
              ),
            ),
          ),
          InkWell(
            borderRadius: const BorderRadius.horizontal(
              right: Radius.circular(12),
            ),
            onTap: onLogReps,
            child: Padding(
              padding: const EdgeInsets.only(right: 9, left: 2, top: 8, bottom: 8),
              child: Icon(
                Icons.tune_rounded,
                size: 14,
                color: isCompleted
                    ? theme.colorScheme.onPrimary.withValues(alpha: 0.85)
                    : semantic.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
