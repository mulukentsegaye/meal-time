import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meal_time/core/domain/models/hydration_models.dart';
import 'package:meal_time/core/domain/models/meal_models.dart';
import 'package:meal_time/core/domain/models/progress_models.dart';
import 'package:meal_time/core/domain/models/workout_models.dart';
import 'package:meal_time/core/providers/app_providers.dart';
import 'package:meal_time/core/theme/app_colors.dart';
import 'package:meal_time/core/utils/time_utils.dart';
import 'package:meal_time/core/widgets/detail_sheet_widgets.dart';
import 'package:meal_time/core/widgets/status_pill.dart';
import 'package:meal_time/features/progress/presentation/widgets/weight_detail_sheets.dart';

/// Opens a comprehensive interactive day-by-day view of everything tracked on
/// [initialDate] (weight & BMI at that time, meals, hydration logs, workout sets).
Future<void> showDayTrackedDetailsSheet(
  BuildContext context, {
  required DateTime initialDate,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _DayTrackedDetailsSheet(initialDate: initialDate),
  );
}

class _DayTrackedDetailsSheet extends ConsumerStatefulWidget {
  const _DayTrackedDetailsSheet({required this.initialDate});

  final DateTime initialDate;

  @override
  ConsumerState<_DayTrackedDetailsSheet> createState() =>
      _DayTrackedDetailsSheetState();
}

class _DayTrackedDetailsSheetState
    extends ConsumerState<_DayTrackedDetailsSheet> {
  late DateTime _selectedDate;

  @override
  void initState() {
    super.initState();
    _selectedDate = DateTime(
      widget.initialDate.year,
      widget.initialDate.month,
      widget.initialDate.day,
    );
  }

  void _shiftDay(int delta) {
    final candidate = _selectedDate.add(Duration(days: delta));
    final today = _dateOnly(DateTime.now());
    if (candidate.isAfter(today)) return;
    HapticFeedback.selectionClick();
    setState(() => _selectedDate = candidate);
  }

  static DateTime _dateOnly(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

  @override
  Widget build(BuildContext context) {
    final today = _dateOnly(DateTime.now());
    final canGoNext = _selectedDate.isBefore(today);
    final isToday = _selectedDate == today;
    final dateKey = TimeUtils.toDateKey(_selectedDate);

    final profile = ref.watch(userProfileProvider).asData?.value;
    final weights =
        ref.watch(weightEntriesProvider).asData?.value ?? const <WeightEntryModel>[];
    final meals =
        ref.watch(dailyMealLogsByDateProvider(dateKey)).asData?.value ??
            const <DailyMealLogModel>[];
    final hydrationLogs =
        ref.watch(dailyHydrationLogsByDateProvider(dateKey)).asData?.value ??
            const <HydrationLogModel>[];
    final workoutLogs =
        ref.watch(dailyWorkoutLogsByDateProvider(dateKey)).asData?.value ??
            const <WorkoutSetLogModel>[];
    final exercises =
        ref.watch(workoutExercisesProvider).asData?.value ??
            const <WorkoutExerciseModel>[];

    final heightCm = profile?.heightCm ?? 0;
    final startKg = profile?.startingWeightKg ?? 0;
    final waterGoalMl = profile?.dailyWaterGoalMl ?? 2500;

    // Weight entries recorded specifically on this day vs latest as of this day.
    final sameDayWeights = weights
        .where((w) => TimeUtils.toDateKey(w.recordedAt) == dateKey)
        .toList();
    final endOfSelectedDay = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
      23,
      59,
      59,
    );
    final weightsUpToDate =
        weights.where((w) => !w.recordedAt.isAfter(endOfSelectedDay)).toList();

    final WeightEntryModel? activeEntry = sameDayWeights.isNotEmpty
        ? sameDayWeights.last
        : (weightsUpToDate.isNotEmpty ? weightsUpToDate.last : null);
    final effectiveWeightKg = activeEntry?.weightKg ?? startKg;
    final bmiAtTime = TimeUtils.calculateBmi(
      heightCm: heightCm,
      weightKg: effectiveWeightKg,
    );

    final completedMeals = meals.where((m) => m.isCompleted).toList();
    final consumedKcal =
        completedMeals.fold<int>(0, (sum, m) => sum + m.calories);
    final plannedKcal = meals.fold<int>(0, (sum, m) => sum + m.calories);
    final totalWaterMl =
        hydrationLogs.fold<int>(0, (sum, h) => sum + h.amountMl);

    final exerciseById = {for (final e in exercises) e.id: e};
    final completedSetLogs =
        workoutLogs.where((l) => l.isCompleted).toList();
    final setsByExercise = <String, List<WorkoutSetLogModel>>{};
    for (final log in completedSetLogs) {
      setsByExercise.putIfAbsent(log.exerciseId, () => []).add(log);
    }

    final theme = Theme.of(context);
    final semantic = context.semanticColors;

    return DetailSheetScaffold(
      title: isToday ? 'Today\'s Tracked Details' : 'Day Tracked Details',
      subtitle: TimeUtils.formatFullDate(_selectedDate),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: 'Previous day',
            visualDensity: VisualDensity.compact,
            onPressed: () => _shiftDay(-1),
            icon: const Icon(Icons.chevron_left_rounded),
          ),
          IconButton(
            tooltip: 'Pick date',
            visualDensity: VisualDensity.compact,
            onPressed: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: _selectedDate,
                firstDate: DateTime(2020),
                lastDate: today,
              );
              if (picked != null) {
                setState(() => _selectedDate = _dateOnly(picked));
              }
            },
            icon: const Icon(Icons.calendar_today_outlined, size: 18),
          ),
          IconButton(
            tooltip: 'Next day',
            visualDensity: VisualDensity.compact,
            onPressed: canGoNext ? () => _shiftDay(1) : null,
            icon: const Icon(Icons.chevron_right_rounded),
          ),
        ],
      ),
      children: [
        DetailSectionLabel(
          'Weight & BMI At That Time',
          trailing: sameDayWeights.isEmpty
              ? TextButton(
                  style: TextButton.styleFrom(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  onPressed: () => showLogOrEditWeightSheet(
                    context: context,
                    ref: ref,
                    suggestedWeight:
                        effectiveWeightKg > 0 ? effectiveWeightKg : 60.0,
                    initialDate: DateTime(
                      _selectedDate.year,
                      _selectedDate.month,
                      _selectedDate.day,
                      8,
                      0,
                    ),
                  ),
                  child: const Text('+ Log for Day'),
                )
              : null,
        ),
        const SizedBox(height: 8),
        DetailSurfaceBox(
          onTap: activeEntry != null
              ? () => showWeightEntryDetailSheet(
                    context,
                    entryId: activeEntry.id,
                  )
              : null,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          effectiveWeightKg > 0
                              ? '${effectiveWeightKg.toStringAsFixed(1)} kg'
                              : '--',
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          sameDayWeights.isNotEmpty
                              ? 'Logged on ${TimeUtils.formatShortDate(_selectedDate)} · tap for full weigh-in details'
                              : (activeEntry != null
                                  ? 'As of ${TimeUtils.formatShortDate(_selectedDate)} (logged ${TimeUtils.formatShortDate(activeEntry.recordedAt)})'
                                  : 'Baseline starting weight'),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: semantic.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (heightCm > 0 && effectiveWeightKg > 0) ...[
                    const SizedBox(width: 8),
                    StatusPill(
                      label: 'BMI ${bmiAtTime.toStringAsFixed(1)}',
                      tone: bmiAtTime >= 18.5 && bmiAtTime < 25.0
                          ? StatusPillTone.emerald
                          : StatusPillTone.amber,
                    ),
                  ],
                  if (activeEntry != null) ...[
                    const SizedBox(width: 4),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: semantic.textSecondary,
                    ),
                  ],
                ],
              ),
              if (heightCm > 0 && effectiveWeightKg > 0) ...[
                const SizedBox(height: 6),
                Text(
                  '${TimeUtils.bmiCategory(bmiAtTime)} · Height ${heightCm.toStringAsFixed(0)} cm',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: semantic.textSecondary,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        DetailSectionLabel(
          'Meals & Calories',
          trailing: meals.isEmpty
              ? null
              : Text(
                  '${completedMeals.length}/${meals.length} · ${TimeUtils.formatCount(consumedKcal)}/${TimeUtils.formatCount(plannedKcal)} kcal',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: semantic.textSecondary,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
        ),
        const SizedBox(height: 8),
        if (meals.isEmpty)
          DetailSurfaceBox(
            child: Text(
              'No meal logs recorded for ${TimeUtils.formatShortDate(_selectedDate)}.',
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
                for (var i = 0; i < meals.length; i++) ...[
                  if (i > 0) Divider(color: semantic.border, height: 14),
                  _MealHistoryRow(
                    meal: meals[i],
                    onToggle: () {
                      HapticFeedback.selectionClick();
                      ref
                          .read(mealTimeControllerProvider)
                          .toggleMealCompleted(meals[i]);
                    },
                  ),
                ],
              ],
            ),
          ),
        const SizedBox(height: 16),
        DetailSectionLabel(
          'Hydration',
          trailing: Text(
            '${TimeUtils.formatCount(totalWaterMl)} / ${TimeUtils.formatCount(waterGoalMl)} ml',
            style: theme.textTheme.labelSmall?.copyWith(
              color: semantic.textSecondary,
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
        const SizedBox(height: 8),
        DetailSurfaceBox(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: waterGoalMl <= 0
                      ? 0
                      : (totalWaterMl / waterGoalMl).clamp(0.0, 1.0),
                  minHeight: 7,
                  backgroundColor: semantic.border,
                  valueColor:
                      AlwaysStoppedAnimation<Color>(theme.colorScheme.primary),
                ),
              ),
              const SizedBox(height: 10),
              if (hydrationLogs.isEmpty)
                Text(
                  'No water logs recorded for this date.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: semantic.textSecondary,
                  ),
                )
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: hydrationLogs.map((log) {
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surface,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: semantic.border),
                      ),
                      child: Text(
                        '+${log.amountMl} ml · ${TimeUtils.formatClockTime(log.loggedAt)}',
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    );
                  }).toList(),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        DetailSectionLabel(
          'Workout',
          trailing: completedSetLogs.isEmpty
              ? null
              : Text(
                  '${completedSetLogs.length} sets logged',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: semantic.completedForeground,
                    fontWeight: FontWeight.w700,
                  ),
                ),
        ),
        const SizedBox(height: 8),
        if (completedSetLogs.isEmpty)
          DetailSurfaceBox(
            child: Text(
              'No workout sets completed on ${TimeUtils.formatShortDate(_selectedDate)}.',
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
                for (var i = 0; i < setsByExercise.entries.length; i++) ...[
                  if (i > 0) Divider(color: semantic.border, height: 14),
                  Builder(
                    builder: (_) {
                      final entry = setsByExercise.entries.elementAt(i);
                      final exName =
                          exerciseById[entry.key]?.name ?? 'Exercise';
                      final setsText = entry.value.map((s) {
                        final reps = s.repsCompleted != null
                            ? '${s.repsCompleted}'
                            : '✓';
                        return 'S${s.setNumber}: $reps';
                      }).join(' · ');
                      return Row(
                        children: [
                          Icon(
                            Icons.check_circle_rounded,
                            size: 16,
                            color: theme.colorScheme.primary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  exName,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  setsText,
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

class _MealHistoryRow extends StatelessWidget {
  const _MealHistoryRow({
    required this.meal,
    required this.onToggle,
  });

  final DailyMealLogModel meal;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;

    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onToggle,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Icon(
                meal.isCompleted
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                size: 18,
                color: meal.isCompleted
                    ? theme.colorScheme.primary
                    : semantic.textSecondary,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          meal.title,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Text(
                        '${meal.calories} kcal',
                        style: theme.textTheme.labelMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    meal.isCompleted && meal.completedAt != null
                        ? 'Scheduled ${TimeUtils.formatTimeOfDay(meal.hour, meal.minute)} · Checked at ${TimeUtils.formatClockTime(meal.completedAt!)}'
                        : 'Scheduled ${TimeUtils.formatTimeOfDay(meal.hour, meal.minute)}',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: meal.isCompleted
                          ? semantic.completedForeground
                          : semantic.textSecondary,
                    ),
                  ),
                  if (meal.description.trim().isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      meal.description,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: semantic.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
