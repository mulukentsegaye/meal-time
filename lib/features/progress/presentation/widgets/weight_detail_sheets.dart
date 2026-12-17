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
import 'package:meal_time/features/progress/presentation/widgets/day_tracked_details_sheet.dart';

/// Opens the Log or Edit Weigh-In bottom sheet.
Future<void> showLogOrEditWeightSheet({
  required BuildContext context,
  required WidgetRef ref,
  required double suggestedWeight,
  WeightEntryModel? existingEntry,
  DateTime? initialDate,
}) async {
  final weightController = TextEditingController(
    text: (existingEntry?.weightKg ?? suggestedWeight).toStringAsFixed(1),
  );
  final noteController = TextEditingController(text: existingEntry?.note ?? '');
  final formKey = GlobalKey<FormState>();
  var selectedDate =
      existingEntry?.recordedAt ?? initialDate ?? DateTime.now();

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) {
        final theme = Theme.of(ctx);
        final semantic = ctx.semanticColors;
        final bottomInset = MediaQuery.of(ctx).viewInsets.bottom;

        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + bottomInset),
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: semantic.border,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  existingEntry == null ? 'Log Weigh-In' : 'Edit Weigh-In',
                  style: theme.textTheme.titleLarge,
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: weightController,
                        autofocus: true,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Weight (kg)',
                          hintText: '53.5',
                        ),
                        validator: (v) {
                          final parsed = double.tryParse(v?.trim() ?? '');
                          if (parsed == null || parsed < 25 || parsed > 250) {
                            return 'Enter valid kg';
                          }
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: ctx,
                            initialDate: selectedDate,
                            firstDate: DateTime(2020),
                            lastDate: DateTime.now().add(
                              const Duration(days: 1),
                            ),
                          );
                          if (picked != null) {
                            setState(() {
                              selectedDate = DateTime(
                                picked.year,
                                picked.month,
                                picked.day,
                                selectedDate.hour,
                                selectedDate.minute,
                              );
                            });
                          }
                        },
                        child: InputDecorator(
                          decoration: const InputDecoration(
                            labelText: 'Date',
                            suffixIcon: Icon(
                              Icons.calendar_today_outlined,
                              size: 17,
                            ),
                          ),
                          child: Text(TimeUtils.formatShortDate(selectedDate)),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: noteController,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Note (optional)',
                    hintText: 'e.g. Morning fasted weigh-in',
                  ),
                ),
                const SizedBox(height: 20),
                FilledButton(
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: () async {
                    if (!(formKey.currentState?.validate() ?? false)) return;
                    final weightKg = double.parse(weightController.text.trim());
                    final repo = ref.read(weightRepositoryProvider);
                    if (existingEntry == null) {
                      await repo.addWeightEntry(
                        weightKg: weightKg,
                        recordedAt: selectedDate,
                        note: noteController.text,
                      );
                    } else {
                      await repo.updateWeightEntry(
                        id: existingEntry.id,
                        weightKg: weightKg,
                        recordedAt: selectedDate,
                        note: noteController.text,
                      );
                    }
                    if (ctx.mounted) {
                      HapticFeedback.lightImpact();
                      Navigator.of(ctx).pop();
                    }
                  },
                  child: Text(
                    existingEntry == null ? 'Save Weigh-In' : 'Save Changes',
                  ),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
  weightController.dispose();
  noteController.dispose();
}

/// Opens a detail sheet for a specific weigh-in entry, including BMI at that time,
/// delta comparisons, and tracked activity from that day.
Future<void> showWeightEntryDetailSheet(
  BuildContext context, {
  required String entryId,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _WeightEntryDetailSheet(entryId: entryId),
  );
}

class _WeightEntryDetailSheet extends ConsumerWidget {
  const _WeightEntryDetailSheet({required this.entryId});

  final String entryId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(userProfileProvider).asData?.value;
    final entries =
        ref.watch(weightEntriesProvider).asData?.value ?? const <WeightEntryModel>[];

    final index = entries.indexWhere((e) => e.id == entryId);
    if (index == -1) {
      return DetailSheetScaffold(
        title: 'Weigh-In Not Found',
        children: [
          Text(
            'This weight entry was removed.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ],
      );
    }

    final entry = entries[index];
    final previous = index > 0 ? entries[index - 1] : null;
    final latest = entries.last;

    final heightCm = profile?.heightCm ?? 0;
    final startWeight = profile?.startingWeightKg ?? entry.weightKg;
    final waterGoalMl = profile?.dailyWaterGoalMl ?? 2500;

    final bmi = entry.bmiForHeight(heightCm);
    final prevBmi = previous?.bmiForHeight(heightCm);
    final startBmi = TimeUtils.calculateBmi(
      heightCm: heightCm,
      weightKg: startWeight,
    );

    final deltaPrev = previous != null ? entry.weightKg - previous.weightKg : null;
    final deltaBmiPrev = prevBmi != null ? bmi - prevBmi : null;
    final deltaStart = entry.weightKg - startWeight;
    final deltaBmiStart = bmi - startBmi;
    final deltaLatest = entry.weightKg - latest.weightKg;

    final healthyMinKg = TimeUtils.weightForBmi(heightCm: heightCm, bmi: 18.5);
    final healthyMaxKg = TimeUtils.weightForBmi(heightCm: heightCm, bmi: 24.9);

    final dateKey = TimeUtils.toDateKey(entry.recordedAt);
    final meals =
        ref.watch(dailyMealLogsByDateProvider(dateKey)).asData?.value ??
            const <DailyMealLogModel>[];
    final hydration =
        ref.watch(dailyHydrationLogsByDateProvider(dateKey)).asData?.value ??
            const <HydrationLogModel>[];
    final workoutLogs =
        ref.watch(dailyWorkoutLogsByDateProvider(dateKey)).asData?.value ??
            const <WorkoutSetLogModel>[];

    final completedMeals = meals.where((m) => m.isCompleted).length;
    final consumedCalories = meals
        .where((m) => m.isCompleted)
        .fold<int>(0, (sum, m) => sum + m.calories);
    final totalWaterMl =
        hydration.fold<int>(0, (sum, h) => sum + h.amountMl);
    final completedSets = workoutLogs.where((l) => l.isCompleted).length;

    final theme = Theme.of(context);
    final semantic = context.semanticColors;

    return DetailSheetScaffold(
      title: 'Weigh-In Details',
      subtitle:
          '${TimeUtils.formatFullDate(entry.recordedAt)} · ${TimeUtils.formatClockTime(entry.recordedAt)}',
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: 'Edit weigh-in',
            onPressed: () => showLogOrEditWeightSheet(
              context: context,
              ref: ref,
              suggestedWeight: entry.weightKg,
              existingEntry: entry,
            ),
            icon: const Icon(Icons.edit_outlined, size: 20),
          ),
          if (entries.length > 1)
            IconButton(
              tooltip: 'Delete weigh-in',
              onPressed: () async {
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Delete weigh-in?'),
                    content: Text(
                      'Remove ${entry.weightKg.toStringAsFixed(1)} kg from ${TimeUtils.formatDateWithYear(entry.recordedAt)}?',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.of(ctx).pop(false),
                        child: const Text('Cancel'),
                      ),
                      TextButton(
                        onPressed: () => Navigator.of(ctx).pop(true),
                        child: const Text('Delete'),
                      ),
                    ],
                  ),
                );
                if (confirm == true && context.mounted) {
                  await ref
                      .read(weightRepositoryProvider)
                      .softDeleteWeightEntry(entry.id);
                  if (context.mounted) Navigator.of(context).pop();
                }
              },
              icon: Icon(
                Icons.delete_outline_rounded,
                size: 20,
                color: theme.colorScheme.error,
              ),
            ),
        ],
      ),
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: DetailMetricTile(
                label: 'Weight',
                value: '${entry.weightKg.toStringAsFixed(1)} kg',
                subtitle: entry.id == latest.id
                    ? 'Latest recorded'
                    : '${_signedKg(deltaLatest)} vs latest',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: DetailMetricTile(
                label: 'BMI At That Time',
                value: heightCm > 0 ? bmi.toStringAsFixed(1) : '--',
                subtitle: heightCm > 0
                    ? '${heightCm.toStringAsFixed(0)} cm baseline'
                    : 'Height unset',
                highlightEmerald: bmi >= 18.5 && bmi < 25.0,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (heightCm > 0) ...[
          DetailSurfaceBox(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    StatusPill(
                      label:
                          'BMI ${bmi.toStringAsFixed(1)} · ${TimeUtils.bmiCategory(bmi)}',
                      tone: bmi >= 18.5 && bmi < 25.0
                          ? StatusPillTone.emerald
                          : StatusPillTone.amber,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                BmiSpectrumBar(bmi: bmi, heightCm: heightCm),
                const SizedBox(height: 8),
                Text(
                  'Healthy BMI weight range for ${heightCm.toStringAsFixed(0)} cm: '
                  '${healthyMinKg.toStringAsFixed(1)} – ${healthyMaxKg.toStringAsFixed(1)} kg',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: semantic.textSecondary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
        ],
        const DetailSectionLabel('Progression'),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: DetailMetricTile(
                label: 'vs Previous',
                value: deltaPrev == null ? 'Initial' : _signedKg(deltaPrev),
                subtitle: deltaBmiPrev == null || heightCm <= 0
                    ? (previous == null
                        ? 'First weigh-in'
                        : TimeUtils.formatShortDate(previous.recordedAt))
                    : 'BMI ${_signedBmi(deltaBmiPrev)} · from ${TimeUtils.formatShortDate(previous!.recordedAt)}',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: DetailMetricTile(
                label: 'vs Start',
                value: _signedKg(deltaStart),
                subtitle: heightCm > 0
                    ? 'BMI ${_signedBmi(deltaBmiStart)} from ${startWeight.toStringAsFixed(1)} kg'
                    : 'Start ${startWeight.toStringAsFixed(1)} kg',
              ),
            ),
          ],
        ),
        if (entry.note != null && entry.note!.trim().isNotEmpty) ...[
          const SizedBox(height: 14),
          const DetailSectionLabel('Note'),
          const SizedBox(height: 8),
          DetailSurfaceBox(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.notes_rounded,
                  size: 17,
                  color: semantic.textSecondary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(entry.note!, style: theme.textTheme.bodyMedium),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 16),
        DetailSectionLabel(
          'Tracked on ${TimeUtils.formatShortDate(entry.recordedAt)}',
          trailing: TextButton(
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            onPressed: () {
              final navigator = Navigator.of(context);
              navigator.pop();
              showDayTrackedDetailsSheet(
                navigator.context,
                initialDate: entry.recordedAt,
              );
            },
            child: const Text('Full Day Breakdown'),
          ),
        ),
        const SizedBox(height: 8),
        DetailSurfaceBox(
          onTap: () {
            final navigator = Navigator.of(context);
            navigator.pop();
            showDayTrackedDetailsSheet(
              navigator.context,
              initialDate: entry.recordedAt,
            );
          },
          child: Column(
            children: [
              _SnapshotRow(
                icon: Icons.restaurant_menu_rounded,
                label: 'Meals & Calories',
                value: meals.isEmpty
                    ? 'None recorded'
                    : '$completedMeals/${meals.length} · ${TimeUtils.formatCount(consumedCalories)} kcal',
              ),
              const SizedBox(height: 10),
              _SnapshotRow(
                icon: Icons.water_drop_outlined,
                label: 'Hydration',
                value: totalWaterMl == 0
                    ? 'None recorded'
                    : '${TimeUtils.formatCount(totalWaterMl)} / ${TimeUtils.formatCount(waterGoalMl)} ml',
              ),
              const SizedBox(height: 10),
              _SnapshotRow(
                icon: Icons.fitness_center_rounded,
                label: 'Workout',
                value: completedSets == 0
                    ? 'No sets logged'
                    : '$completedSets sets completed',
              ),
            ],
          ),
        ),
      ],
    );
  }

  static String _signedKg(double delta) {
    final prefix = delta >= 0 ? '+' : '';
    return '$prefix${delta.toStringAsFixed(1)} kg';
  }

  static String _signedBmi(double delta) {
    final prefix = delta >= 0 ? '+' : '';
    return '$prefix${delta.toStringAsFixed(1)}';
  }
}

class _SnapshotRow extends StatelessWidget {
  const _SnapshotRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;
    return Row(
      children: [
        Icon(icon, size: 17, color: theme.colorScheme.primary),
        const SizedBox(width: 10),
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: semantic.textSecondary,
          ),
        ),
        const Spacer(),
        Text(
          value,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurface,
            fontWeight: FontWeight.w700,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

/// Shows the complete list of all recorded weigh-ins with BMI and delta for every date.
Future<void> showAllWeightEntriesSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => const _AllWeightEntriesSheet(),
  );
}

class _AllWeightEntriesSheet extends ConsumerWidget {
  const _AllWeightEntriesSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(userProfileProvider).asData?.value;
    final entries =
        ref.watch(weightEntriesProvider).asData?.value ?? const <WeightEntryModel>[];
    final heightCm = profile?.heightCm ?? 0;

    final theme = Theme.of(context);
    final semantic = context.semanticColors;
    final reversed = entries.reversed.toList();

    return DetailSheetScaffold(
      title: 'All Weigh-Ins',
      subtitle:
          '${entries.length} ${entries.length == 1 ? 'entry' : 'entries'} · tap any date for BMI & tracked logs',
      children: [
        if (reversed.isEmpty)
          Text(
            'No weigh-ins recorded yet.',
            style: theme.textTheme.bodyMedium,
          )
        else
          for (var rIdx = 0; rIdx < reversed.length; rIdx++) ...[
            Builder(
              builder: (ctx) {
                final entry = reversed[rIdx];
                final origIdx = entries.length - 1 - rIdx;
                final prev = origIdx > 0 ? entries[origIdx - 1] : null;
                final delta =
                    prev != null ? entry.weightKg - prev.weightKg : null;
                final bmi = entry.bmiForHeight(heightCm);

                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: DetailSurfaceBox(
                    onTap: () => showWeightEntryDetailSheet(
                      context,
                      entryId: entry.id,
                    ),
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
                                    '${entry.weightKg.toStringAsFixed(1)} kg',
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                  if (heightCm > 0) ...[
                                    const SizedBox(width: 8),
                                    StatusPill(
                                      label: 'BMI ${bmi.toStringAsFixed(1)}',
                                      tone: bmi >= 18.5 && bmi < 25.0
                                          ? StatusPillTone.emerald
                                          : StatusPillTone.neutral,
                                    ),
                                  ],
                                  if (delta != null) ...[
                                    const SizedBox(width: 8),
                                    Text(
                                      '${delta >= 0 ? '+' : ''}${delta.toStringAsFixed(1)} kg',
                                      style: theme.textTheme.labelSmall?.copyWith(
                                        color: delta >= 0
                                            ? semantic.completedForeground
                                            : semantic.textSecondary,
                                        fontWeight: FontWeight.w700,
                                        fontFeatures: const [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 3),
                              Text(
                                entry.note != null && entry.note!.isNotEmpty
                                    ? '${TimeUtils.formatDateWithYear(entry.recordedAt)} · ${entry.note}'
                                    : TimeUtils.formatFullDate(entry.recordedAt),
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

/// Shows baseline body metrics, BMI spectrum, and target healthy weight bands.
Future<void> showBmiBaselineDetailSheet(
  BuildContext context, {
  VoidCallback? onEditStats,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _BmiBaselineDetailSheet(onEditStats: onEditStats),
  );
}

class _BmiBaselineDetailSheet extends ConsumerWidget {
  const _BmiBaselineDetailSheet({this.onEditStats});

  final VoidCallback? onEditStats;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(userProfileProvider).asData?.value;
    final entries =
        ref.watch(weightEntriesProvider).asData?.value ?? const <WeightEntryModel>[];

    final heightCm = profile?.heightCm ?? 0;
    final startingKg = profile?.startingWeightKg ?? 0;
    final currentKg = entries.isNotEmpty ? entries.last.weightKg : startingKg;
    final currentBmi =
        TimeUtils.calculateBmi(heightCm: heightCm, weightKg: currentKg);
    final startBmi =
        TimeUtils.calculateBmi(heightCm: heightCm, weightKg: startingKg);

    final healthyMinKg = TimeUtils.weightForBmi(heightCm: heightCm, bmi: 18.5);
    final midKg = TimeUtils.weightForBmi(heightCm: heightCm, bmi: 22.0);
    final healthyMaxKg = TimeUtils.weightForBmi(heightCm: heightCm, bmi: 24.9);

    final theme = Theme.of(context);
    final semantic = context.semanticColors;

    return DetailSheetScaffold(
      title: 'Body Metrics & BMI',
      subtitle: profile == null
          ? 'Profile baseline details'
          : '${profile.goalType.title} · ${TimeUtils.formatCount(profile.activeCalorieTarget)} kcal/day',
      trailing: onEditStats == null
          ? null
          : TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                onEditStats!();
              },
              child: const Text('Edit Stats'),
            ),
      bottomAction: FilledButton.icon(
        onPressed: () {
          final navigator = Navigator.of(context);
          navigator.pop();
          showLogOrEditWeightSheet(
            context: navigator.context,
            ref: ref,
            suggestedWeight: currentKg > 0 ? currentKg : 60.0,
          );
        },
        icon: const Icon(Icons.add_rounded, size: 18),
        label: const Text('Log Weigh-In'),
      ),
      children: [
        Row(
          children: [
            Expanded(
              child: DetailMetricTile(
                label: 'Current BMI',
                value: heightCm > 0 ? currentBmi.toStringAsFixed(1) : '--',
                subtitle: TimeUtils.bmiCategory(currentBmi),
                highlightEmerald: currentBmi >= 18.5 && currentBmi < 25.0,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: DetailMetricTile(
                label: 'Starting BMI',
                value: heightCm > 0 ? startBmi.toStringAsFixed(1) : '--',
                subtitle: 'At ${startingKg.toStringAsFixed(1)} kg',
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (heightCm > 0) ...[
          DetailSurfaceBox(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                BmiSpectrumBar(bmi: currentBmi, heightCm: heightCm),
                const SizedBox(height: 12),
                Text(
                  'Weight Reference for ${heightCm.toStringAsFixed(0)} cm',
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                _SnapshotRow(
                  icon: Icons.south_east_rounded,
                  label: 'Healthy lower threshold (BMI 18.5)',
                  value: '${healthyMinKg.toStringAsFixed(1)} kg',
                ),
                const SizedBox(height: 6),
                _SnapshotRow(
                  icon: Icons.adjust_rounded,
                  label: 'Balanced midpoint (BMI 22.0)',
                  value: '${midKg.toStringAsFixed(1)} kg',
                ),
                const SizedBox(height: 6),
                _SnapshotRow(
                  icon: Icons.north_east_rounded,
                  label: 'Healthy upper threshold (BMI 24.9)',
                  value: '${healthyMaxKg.toStringAsFixed(1)} kg',
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (currentBmi < 18.5 && healthyMinKg > currentKg)
            Text(
              'You are ${(healthyMinKg - currentKg).toStringAsFixed(1)} kg from entering the 18.5+ healthy BMI band.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: semantic.textSecondary,
              ),
            ),
        ],
      ],
    );
  }
}
