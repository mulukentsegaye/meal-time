import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meal_time/core/domain/models/progress_models.dart';
import 'package:meal_time/core/providers/app_providers.dart';
import 'package:meal_time/core/theme/app_colors.dart';
import 'package:meal_time/core/utils/time_utils.dart';
import 'package:meal_time/core/widgets/app_card.dart';
import 'package:meal_time/core/widgets/status_pill.dart';
import 'package:meal_time/features/progress/presentation/widgets/calorie_phase_card.dart';
import 'package:meal_time/features/progress/presentation/widgets/consistency_card.dart';
import 'package:meal_time/features/progress/presentation/widgets/day_tracked_details_sheet.dart';
import 'package:meal_time/features/progress/presentation/widgets/weight_chart_card.dart';
import 'package:meal_time/features/progress/presentation/widgets/weight_detail_sheets.dart';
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

    final heightCm = profile?.heightCm ?? 0;
    final startingKg = profile?.startingWeightKg ?? 0;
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
                              onTap: weights.isNotEmpty
                                  ? () => showWeightEntryDetailSheet(
                                        context,
                                        entryId: weights.last.id,
                                      )
                                  : () => showBmiBaselineDetailSheet(
                                        context,
                                        onEditStats: profile == null
                                            ? null
                                            : () => _showEditStatsDialog(
                                                  context: context,
                                                  ref: ref,
                                                  profile: profile,
                                                ),
                                      ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _StatTile(
                              label: 'Height',
                              value: '${heightCm.toStringAsFixed(0)} cm',
                              sub: 'Baseline profile',
                              onTap: () => showBmiBaselineDetailSheet(
                                context,
                                onEditStats: profile == null
                                    ? null
                                    : () => _showEditStatsDialog(
                                          context: context,
                                          ref: ref,
                                          profile: profile,
                                        ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _StatTile(
                              label: 'BMI',
                              value: bmi.toStringAsFixed(1),
                              sub: bmi < 18.5 ? 'Gain phase' : 'Balanced',
                              onTap: () => showBmiBaselineDetailSheet(
                                context,
                                onEditStats: profile == null
                                    ? null
                                    : () => _showEditStatsDialog(
                                          context: context,
                                          ref: ref,
                                          profile: profile,
                                        ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      InkWell(
                        borderRadius: BorderRadius.circular(999),
                        onTap: () => showBmiBaselineDetailSheet(
                          context,
                          onEditStats: profile == null
                              ? null
                              : () => _showEditStatsDialog(
                                    context: context,
                                    ref: ref,
                                    profile: profile,
                                  ),
                        ),
                        child: StatusPill(
                          label:
                              'BMI ${bmi.toStringAsFixed(1)} · ${TimeUtils.bmiCategory(bmi)}',
                          tone: bmi >= 18.5
                              ? StatusPillTone.emerald
                              : StatusPillTone.neutral,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                WeightChartCard(
                  entries: weights,
                  heightCm: heightCm,
                  onAddWeighIn: () => showLogOrEditWeightSheet(
                    context: context,
                    ref: ref,
                    suggestedWeight: currentKg,
                  ),
                  onSelectEntry: (entry) => showWeightEntryDetailSheet(
                    context,
                    entryId: entry.id,
                  ),
                  onViewAll: () => showAllWeightEntriesSheet(context),
                  onDeleteEntry: (entry) => ref
                      .read(weightRepositoryProvider)
                      .softDeleteWeightEntry(entry.id),
                ),
                const SizedBox(height: 12),
                CaloriePhaseCard(
                  activePhase: profile?.caloriePhase ?? CaloriePhase.week4,
                  customCalories: profile?.customCalorieTarget ?? 2500,
                  onSelectPhase: (phase, custom) {
                    ref.read(weightRepositoryProvider).updateCaloriePhase(
                          phase: phase,
                          customCalories: custom,
                        );
                  },
                ),
                const SizedBox(height: 12),
                if (consistency != null)
                  ConsistencyCard(
                    summary: consistency,
                    onSelectDay: (day) => showDayTrackedDetailsSheet(
                      context,
                      initialDate: day.date,
                    ),
                    onOpenCalendar: () => showDayTrackedDetailsSheet(
                      context,
                      initialDate: DateTime.now(),
                    ),
                  )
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
    this.onTap,
  });

  final String label;
  final String value;
  final String sub;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;
    final radius = BorderRadius.circular(12);
    return Container(
      decoration: BoxDecoration(
        color: semantic.subtleFill,
        borderRadius: radius,
        border: Border.all(color: semantic.border),
      ),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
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
          ),
        ),
      ),
    );
  }
}
