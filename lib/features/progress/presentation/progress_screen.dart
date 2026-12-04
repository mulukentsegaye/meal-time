import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meal_time/core/domain/models/progress_models.dart';
import 'package:meal_time/core/providers/app_providers.dart';
import 'package:meal_time/core/theme/app_colors.dart';
import 'package:meal_time/core/utils/time_utils.dart';
import 'package:meal_time/core/widgets/app_card.dart';
import 'package:meal_time/core/widgets/status_pill.dart';
import 'package:meal_time/features/progress/presentation/widgets/calorie_phase_card.dart';
import 'package:meal_time/features/progress/presentation/widgets/consistency_card.dart';
import 'package:meal_time/features/progress/presentation/widgets/weight_chart_card.dart';
import 'package:meal_time/features/settings/presentation/settings_screen.dart';

class ProgressScreen extends ConsumerWidget {
  const ProgressScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(userProfileProvider);
    final weightsAsync = ref.watch(weightEntriesProvider);
    final consistencyAsync = ref.watch(consistencySummaryProvider);

    final profile = profileAsync.asData?.value;
    final weights = weightsAsync.asData?.value ?? const <WeightEntryModel>[];
    final consistency = consistencyAsync.asData?.value;

    final heightCm = profile?.heightCm ?? 185.0;
    final startingKg = profile?.startingWeightKg ?? 53.0;
    final currentKg = weights.isNotEmpty ? weights.last.weightKg : startingKg;
    final deltaKg = currentKg - startingKg;
    final bmi = TimeUtils.calculateBmi(heightCm: heightCm, weightKg: currentKg);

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
                  Text('Progress', style: theme.textTheme.headlineMedium),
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
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
            sliver: SliverList.list(
              children: [
                AppCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            'Baseline & BMI',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const Spacer(),
                          TextButton(
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            onPressed: profile == null
                                ? null
                                : () => _showEditStatsDialog(
                                      context: context,
                                      ref: ref,
                                      profile: profile,
                                    ),
                            child: const Text('Edit Stats'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _StatTile(
                              label: 'Current Weight',
                              value: '${currentKg.toStringAsFixed(1)} kg',
                              sub: deltaKg == 0
                                  ? 'Start ${startingKg.toStringAsFixed(1)} kg'
                                  : '${deltaKg >= 0 ? '+' : ''}${deltaKg.toStringAsFixed(1)} kg vs start',
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _StatTile(
                              label: 'Height',
                              value: '${heightCm.toStringAsFixed(0)} cm',
                              sub: 'Baseline profile',
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _StatTile(
                              label: 'BMI',
                              value: bmi.toStringAsFixed(1),
                              sub: bmi < 18.5 ? 'Gain phase' : 'Balanced',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      StatusPill(
                        label:
                            'BMI ${bmi.toStringAsFixed(1)} · ${TimeUtils.bmiCategory(bmi)}',
                        tone: bmi >= 18.5
                            ? StatusPillTone.emerald
                            : StatusPillTone.neutral,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                WeightChartCard(
                  entries: weights,
                  onAddWeighIn: () => _showAddWeightSheet(
                    context: context,
                    ref: ref,
                    suggestedWeight: currentKg,
                  ),
                  onDeleteEntry: (entry) => ref
                      .read(weightRepositoryProvider)
                      .softDeleteWeightEntry(entry.id),
                ),
                const SizedBox(height: 12),
                CaloriePhaseCard(
                  activePhase: profile?.caloriePhase ?? CaloriePhase.week4,
                  customCalories: profile?.customCalorieTarget ?? 2900,
                  onSelectPhase: (phase, custom) {
                    ref.read(weightRepositoryProvider).updateCaloriePhase(
                          phase: phase,
                          customCalories: custom,
                        );
                  },
                ),
                const SizedBox(height: 12),
                if (consistency != null)
                  ConsistencyCard(summary: consistency)
                else
                  AppCard(
                    padding: const EdgeInsets.all(20),
                    child: Center(
                      child: Text(
                        'Calculating 7-day consistency...',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: semantic.textSecondary,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showAddWeightSheet({
    required BuildContext context,
    required WidgetRef ref,
    required double suggestedWeight,
  }) async {
    final weightController =
        TextEditingController(text: suggestedWeight.toStringAsFixed(1));
    final noteController = TextEditingController();
    final formKey = GlobalKey<FormState>();
    var selectedDate = DateTime.now();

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
                  Text('Log Weigh-In', style: theme.textTheme.titleLarge),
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
                              setState(() => selectedDate = picked);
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
                      await ref.read(weightRepositoryProvider).addWeightEntry(
                            weightKg:
                                double.parse(weightController.text.trim()),
                            recordedAt: selectedDate,
                            note: noteController.text,
                          );
                      if (ctx.mounted) {
                        HapticFeedback.lightImpact();
                        Navigator.of(ctx).pop();
                      }
                    },
                    child: const Text('Save Weigh-In'),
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

  Future<void> _showEditStatsDialog({
    required BuildContext context,
    required WidgetRef ref,
    required UserProfileModel profile,
  }) async {
    final heightCtrl =
        TextEditingController(text: profile.heightCm.toStringAsFixed(0));
    final startCtrl =
        TextEditingController(text: profile.startingWeightKg.toStringAsFixed(1));
    final formKey = GlobalKey<FormState>();

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit Baseline Stats'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: heightCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(labelText: 'Height (cm)'),
                validator: (v) {
                  final parsed = double.tryParse(v?.trim() ?? '');
                  if (parsed == null || parsed < 100 || parsed > 240) {
                    return 'Enter valid height in cm';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: startCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Starting Weight (kg)',
                ),
                validator: (v) {
                  final parsed = double.tryParse(v?.trim() ?? '');
                  if (parsed == null || parsed < 25 || parsed > 250) {
                    return 'Enter valid starting kg';
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              if (!(formKey.currentState?.validate() ?? false)) return;
              await ref.read(weightRepositoryProvider).updateProfileStats(
                    heightCm: double.parse(heightCtrl.text.trim()),
                    startingWeightKg: double.parse(startCtrl.text.trim()),
                  );
              if (ctx.mounted) Navigator.of(ctx).pop();
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    heightCtrl.dispose();
    startCtrl.dispose();
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.label,
    required this.value,
    required this.sub,
  });

  final String label;
  final String value;
  final String sub;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: semantic.subtleFill,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: semantic.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: semantic.textSecondary,
              fontSize: 10,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 2),
          Text(
            sub,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelSmall?.copyWith(
              color: semantic.textSecondary,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }
}
