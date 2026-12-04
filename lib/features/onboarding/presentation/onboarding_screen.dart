import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meal_time/core/domain/models/progress_models.dart';
import 'package:meal_time/core/domain/services/routine_plan_builder.dart';
import 'package:meal_time/core/providers/app_providers.dart';
import 'package:meal_time/core/theme/app_colors.dart';
import 'package:meal_time/core/utils/time_utils.dart';
import 'package:meal_time/core/widgets/app_card.dart';
import 'package:meal_time/core/widgets/status_pill.dart';

/// Modern 3-step onboarding flow that builds a personalized nutrition,
/// hydration, and workout plan without imposing arbitrary personal defaults.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({
    super.key,
    this.initialProfile,
    this.isRedoFromSettings = false,
  });

  final UserProfileModel? initialProfile;
  final bool isRedoFromSettings;

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _pageController = PageController();
  final _step1FormKey = GlobalKey<FormState>();

  late final TextEditingController _heightController;
  late final TextEditingController _weightController;

  int _step = 0;
  late UserGoal _goal;
  int? _selectedCalories;
  int? _selectedWaterMl;
  late int _mealsPerDay;
  late TimeOfDay _firstMealTime;
  late bool _workoutEnabled;
  late Set<int> _workoutDays;
  late bool _mealRemindersEnabled;
  late bool _waterRemindersEnabled;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    final p = widget.initialProfile;
    _heightController = TextEditingController(
      text: p != null ? p.heightCm.toStringAsFixed(0) : '',
    );
    _weightController = TextEditingController(
      text: p != null ? p.startingWeightKg.toStringAsFixed(1) : '',
    );
    _goal = p?.goalType ?? UserGoal.weightGain;
    _selectedCalories = p?.customCalorieTarget;
    _selectedWaterMl = p?.dailyWaterGoalMl;
    _mealsPerDay = p?.mealsPerDay ?? 5;
    _firstMealTime = TimeOfDay(
      hour: p?.firstMealHour ?? 8,
      minute: p?.firstMealMinute ?? 0,
    );
    _workoutEnabled = p?.workoutEnabled ?? true;
    _workoutDays =
        (p?.workoutDays ?? TimeUtils.defaultWorkoutDays).toSet();
    _mealRemindersEnabled = p?.mealRemindersEnabled ?? true;
    _waterRemindersEnabled = p?.waterRemindersEnabled ?? false;

    _heightController.addListener(_onMeasurementChanged);
    _weightController.addListener(_onMeasurementChanged);
  }

  @override
  void dispose() {
    _pageController.dispose();
    _heightController.dispose();
    _weightController.dispose();
    super.dispose();
  }

  void _onMeasurementChanged() {
    setState(() {});
  }

  double? get _parsedHeight => double.tryParse(_heightController.text.trim());
  double? get _parsedWeight => double.tryParse(_weightController.text.trim());

  int get _suggestedCalories {
    final h = _parsedHeight ?? 172.0;
    final w = _parsedWeight ?? 64.0;
    return RoutinePlanBuilder.suggestDailyCalories(
      heightCm: h,
      weightKg: w,
      goal: _goal,
    );
  }

  int get _suggestedWaterMl {
    final w = _parsedWeight ?? 64.0;
    return RoutinePlanBuilder.suggestDailyWaterMl(weightKg: w);
  }

  int get _effectiveCalories => _selectedCalories ?? _suggestedCalories;
  int get _effectiveWaterMl => _selectedWaterMl ?? _suggestedWaterMl;

  void _goToStep(int target) {
    FocusScope.of(context).unfocus();
    setState(() => _step = target);
    _pageController.animateToPage(
      target,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  void _onContinuePressed() {
    if (_step == 0) {
      if (!(_step1FormKey.currentState?.validate() ?? false)) return;
      HapticFeedback.selectionClick();
      _selectedCalories ??= _suggestedCalories;
      _selectedWaterMl ??= _suggestedWaterMl;
      _goToStep(1);
    } else if (_step == 1) {
      HapticFeedback.selectionClick();
      _goToStep(2);
    } else {
      _finishOnboarding();
    }
  }

  Future<void> _finishOnboarding() async {
    final height = _parsedHeight;
    final weight = _parsedWeight;
    if (height == null || weight == null) {
      _goToStep(0);
      return;
    }

    setState(() => _submitting = true);
    HapticFeedback.mediumImpact();

    final input = OnboardingInput(
      heightCm: height,
      weightKg: weight,
      goal: _goal,
      dailyCalorieTarget: _effectiveCalories,
      dailyWaterGoalMl: _effectiveWaterMl,
      mealsPerDay: _mealsPerDay,
      firstMealHour: _firstMealTime.hour,
      firstMealMinute: _firstMealTime.minute,
      workoutEnabled: _workoutEnabled,
      workoutDays: _workoutDays.toList()..sort(),
      mealRemindersEnabled: _mealRemindersEnabled,
      waterRemindersEnabled: _waterRemindersEnabled,
    );

    await ref.read(mealTimeControllerProvider).completeOnboarding(input);

    if (!mounted) return;
    if (widget.isRedoFromSettings) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Column(
                children: [
                  Row(
                    children: [
                      if (_step > 0)
                        IconButton(
                          tooltip: 'Back',
                          onPressed: _submitting
                              ? null
                              : () => _goToStep(_step - 1),
                          icon: const Icon(Icons.arrow_back_rounded),
                        )
                      else if (widget.isRedoFromSettings)
                        IconButton(
                          tooltip: 'Cancel',
                          onPressed: _submitting
                              ? null
                              : () => Navigator.of(context).pop(),
                          icon: const Icon(Icons.close_rounded),
                        )
                      else
                        const SizedBox(width: 48),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: semantic.completedSurface,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: semantic.completedBorder),
                        ),
                        child: Text(
                          'Step ${_step + 1} of 3',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: semantic.completedForeground,
                            fontWeight: FontWeight.w700,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                      const Spacer(),
                      const SizedBox(width: 48),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: List.generate(3, (index) {
                      final active = index <= _step;
                      return Expanded(
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 240),
                          height: 4,
                          margin: EdgeInsets.only(right: index < 2 ? 6 : 0),
                          decoration: BoxDecoration(
                            color: active
                                ? theme.colorScheme.primary
                                : semantic.border,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      );
                    }),
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView(
                controller: _pageController,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  _buildStepOne(theme, semantic),
                  _buildStepTwo(theme, semantic),
                  _buildStepThree(theme, semantic),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              decoration: BoxDecoration(
                color: theme.scaffoldBackgroundColor,
                border: Border(top: BorderSide(color: semantic.border)),
              ),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: _submitting ? null : _onContinuePressed,
                  child: Text(
                    _submitting
                        ? 'Building your routine...'
                        : _step < 2
                            ? 'Continue'
                            : (widget.isRedoFromSettings
                                ? 'Update My Routine'
                                : 'Build My Routine'),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // -------------------------------------------------------------------------
  // Step 1: Baseline Measurements & Goal
  // -------------------------------------------------------------------------

  Widget _buildStepOne(ThemeData theme, AppSemanticColors semantic) {
    final h = _parsedHeight;
    final w = _parsedWeight;
    final validMeasurements = h != null &&
        w != null &&
        h >= 100 &&
        h <= 240 &&
        w >= 25 &&
        w <= 250;
    final bmi = validMeasurements
        ? TimeUtils.calculateBmi(heightCm: h, weightKg: w)
        : null;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      child: Form(
        key: _step1FormKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Tailor Meal Time to you',
              style: theme.textTheme.headlineMedium,
            ),
            const SizedBox(height: 6),
            Text(
              'Enter your measurements and primary focus. Everything stays private and offline on your device.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: semantic.textSecondary,
              ),
            ),
            const SizedBox(height: 20),
            AppCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Current Measurements',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _heightController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            labelText: 'Height (cm)',
                            hintText: 'e.g. 175',
                          ),
                          validator: (v) {
                            final parsed = double.tryParse(v?.trim() ?? '');
                            if (parsed == null ||
                                parsed < 100 ||
                                parsed > 240) {
                              return '100–240 cm';
                            }
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _weightController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          textInputAction: TextInputAction.done,
                          decoration: const InputDecoration(
                            labelText: 'Weight (kg)',
                            hintText: 'e.g. 64.0',
                          ),
                          validator: (v) {
                            final parsed = double.tryParse(v?.trim() ?? '');
                            if (parsed == null || parsed < 25 || parsed > 250) {
                              return '25–250 kg';
                            }
                            return null;
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    child: bmi != null
                        ? StatusPill(
                            key: ValueKey(bmi.toStringAsFixed(1)),
                            label:
                                'BMI ${bmi.toStringAsFixed(1)} · ${TimeUtils.bmiCategory(bmi)}',
                            tone: StatusPillTone.emerald,
                            icon: Icons.monitor_weight_outlined,
                          )
                        : Text(
                            'Your live BMI and personalized calorie estimate appear here once entered.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: semantic.textSecondary,
                            ),
                          ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Primary Focus',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
            for (final goal in UserGoal.values) ...[
              _GoalOptionCard(
                goal: goal,
                selected: _goal == goal,
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() {
                    _goal = goal;
                    _selectedCalories = null;
                  });
                },
              ),
              const SizedBox(height: 10),
            ],
          ],
        ),
      ),
    );
  }

  // -------------------------------------------------------------------------
  // Step 2: Targets & Meal Rhythm
  // -------------------------------------------------------------------------

  Widget _buildStepTwo(ThemeData theme, AppSemanticColors semantic) {
    final suggestedCal = _suggestedCalories;
    final caloriePresets = <int>{
      suggestedCal,
      2200,
      2500,
      2800,
      3000,
    }.toList()
      ..sort();

    final suggestedWater = _suggestedWaterMl;
    final waterPresets = <int>{
      suggestedWater,
      2500,
      3000,
      3300,
      3500,
    }.toList()
      ..sort();

    final isCustomCal = !caloriePresets.contains(_effectiveCalories);
    final isCustomWater = !waterPresets.contains(_effectiveWaterMl);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Set your daily rhythm',
            style: theme.textTheme.headlineMedium,
          ),
          const SizedBox(height: 6),
          Text(
            'Pick targets that feel sustainable. You can fine-tune any meal or goal anytime.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: semantic.textSecondary,
            ),
          ),
          const SizedBox(height: 20),
          AppCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'Daily Calorie Target',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Spacer(),
                    StatusPill(
                      label: '$_effectiveCalories kcal',
                      tone: StatusPillTone.emerald,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Suggested for your stats & goal: $suggestedCal kcal',
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final kcal in caloriePresets)
                      _ChoiceChipPill(
                        label: kcal == suggestedCal
                            ? '$kcal (Suggested)'
                            : '$kcal',
                        selected: _effectiveCalories == kcal,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() => _selectedCalories = kcal);
                        },
                      ),
                    _ChoiceChipPill(
                      label: isCustomCal
                          ? '$_effectiveCalories (Custom)'
                          : 'Custom',
                      selected: isCustomCal,
                      onTap: () async {
                        final picked = await _promptIntValue(
                          title: 'Custom Calorie Target',
                          label: 'Daily Calories (kcal)',
                          initialValue: _effectiveCalories,
                          min: 1200,
                          max: 6000,
                        );
                        if (picked != null) {
                          setState(() => _selectedCalories = picked);
                        }
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          AppCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'Daily Hydration Goal',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Spacer(),
                    StatusPill(
                      label: '${(_effectiveWaterMl / 1000).toStringAsFixed(1)} L',
                      tone: StatusPillTone.emerald,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Timed between meals so you stay hydrated without dulling appetite.',
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final ml in waterPresets)
                      _ChoiceChipPill(
                        label: ml == suggestedWater
                            ? '${(ml / 1000).toStringAsFixed(1)} L (Suggested)'
                            : '${(ml / 1000).toStringAsFixed(1)} L',
                        selected: _effectiveWaterMl == ml,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() => _selectedWaterMl = ml);
                        },
                      ),
                    _ChoiceChipPill(
                      label: isCustomWater
                          ? '${_effectiveWaterMl}ml (Custom)'
                          : 'Custom',
                      selected: isCustomWater,
                      onTap: () async {
                        final picked = await _promptIntValue(
                          title: 'Custom Water Goal',
                          label: 'Daily Water (ml)',
                          initialValue: _effectiveWaterMl,
                          min: 1000,
                          max: 6000,
                        );
                        if (picked != null) {
                          setState(() => _selectedWaterMl = picked);
                        }
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          AppCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Daily Meal Cadence',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Fewer larger meals or smaller frequent meals & snacks?',
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    for (final count in [3, 4, 5, 6])
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: _MealCountTile(
                            topText: '$count',
                            bottomText: 'meals',
                            selected: _mealsPerDay == count,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(() => _mealsPerDay = count);
                            },
                          ),
                        ),
                      ),
                    Expanded(
                      child: _MealCountTile(
                        topText: ![3, 4, 5, 6].contains(_mealsPerDay)
                            ? '$_mealsPerDay'
                            : '1–8',
                        bottomText: 'custom',
                        selected: ![3, 4, 5, 6].contains(_mealsPerDay),
                        onTap: () async {
                          final picked = await _promptIntValue(
                            title: 'Custom Meal Cadence',
                            label: 'Meals per day (1–8)',
                            initialValue: _mealsPerDay,
                            min: 1,
                            max: 8,
                          );
                          if (picked != null) {
                            setState(() => _mealsPerDay = picked);
                          }
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () async {
                    final picked = await showTimePicker(
                      context: context,
                      initialTime: _firstMealTime,
                    );
                    if (picked != null) {
                      setState(() => _firstMealTime = picked);
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: semantic.subtleFill,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: semantic.border),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.wb_sunny_outlined,
                          size: 18,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          'First meal starts at',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          TimeUtils.formatTimeOfDay(
                            _firstMealTime.hour,
                            _firstMealTime.minute,
                          ),
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.w700,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          Icons.chevron_right_rounded,
                          size: 18,
                          color: semantic.textSecondary,
                        ),
                      ],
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

  // -------------------------------------------------------------------------
  // Step 3: Workout Preference, Alerts & Summary
  // -------------------------------------------------------------------------

  Widget _buildStepThree(ThemeData theme, AppSemanticColors semantic) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Training & gentle alerts',
            style: theme.textTheme.headlineMedium,
          ),
          const SizedBox(height: 6),
          Text(
            'Optionally include a beginner home strength routine and set how reminders notify you.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: semantic.textSecondary,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Strength Routine',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          _BinaryOptionCard(
            icon: Icons.fitness_center_rounded,
            title: 'Include Home Strength Routine',
            subtitle:
                '6 beginner bodyweight & backpack exercises with built-in 60s/90s rest timer.',
            selected: _workoutEnabled,
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() => _workoutEnabled = true);
            },
          ),
          AnimatedCrossFade(
            firstChild: const SizedBox.shrink(),
            secondChild: Padding(
              padding: const EdgeInsets.only(top: 10),
              child: AppCard(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          'Workout Days',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          TimeUtils.formatWorkoutDaysSummary(
                            _workoutDays.toList(),
                          ),
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: semantic.completedForeground,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        _ChoiceChipPill(
                          label: 'M / W / F',
                          selected: _matchesDays(const {1, 3, 5}),
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setState(() => _workoutDays = {1, 3, 5});
                          },
                        ),
                        _ChoiceChipPill(
                          label: 'T / T / S',
                          selected: _matchesDays(const {2, 4, 6}),
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setState(() => _workoutDays = {2, 4, 6});
                          },
                        ),
                        _ChoiceChipPill(
                          label: 'Daily',
                          selected: _workoutDays.length == 7,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setState(
                              () => _workoutDays = {1, 2, 3, 4, 5, 6, 7},
                            );
                          },
                        ),
                        _ChoiceChipPill(
                          label: 'Custom',
                          selected: !_matchesDays(const {1, 3, 5}) &&
                              !_matchesDays(const {2, 4, 6}) &&
                              _workoutDays.length != 7,
                          onTap: () {},
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: List.generate(7, (idx) {
                        final day = idx + 1;
                        final active = _workoutDays.contains(day);
                        return InkWell(
                          borderRadius: BorderRadius.circular(999),
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setState(() {
                              if (active && _workoutDays.length > 1) {
                                _workoutDays.remove(day);
                              } else {
                                _workoutDays.add(day);
                              }
                            });
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            width: 36,
                            height: 36,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: active
                                  ? theme.colorScheme.primary
                                  : semantic.subtleFill,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: active
                                    ? theme.colorScheme.primary
                                    : semantic.border,
                              ),
                            ),
                            child: Text(
                              TimeUtils.weekdayLetter(day),
                              style: theme.textTheme.labelMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: active
                                    ? theme.colorScheme.onPrimary
                                    : semantic.textSecondary,
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                  ],
                ),
              ),
            ),
            crossFadeState: _workoutEnabled
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            duration: const Duration(milliseconds: 220),
          ),
          const SizedBox(height: 10),
          _BinaryOptionCard(
            icon: Icons.restaurant_outlined,
            title: 'Meals & Hydration Only',
            subtitle:
                'Focus purely on calorie intake and hydration timing. You can add workouts anytime.',
            selected: !_workoutEnabled,
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() => _workoutEnabled = false);
            },
          ),
          const SizedBox(height: 20),
          Text(
            'Reminders',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            child: Column(
              children: [
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  value: _mealRemindersEnabled,
                  onChanged: (v) => setState(() => _mealRemindersEnabled = v),
                  title: Text(
                    'Meal & Snack Reminders',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    'Daily local alerts for each scheduled meal',
                    style: theme.textTheme.bodySmall,
                  ),
                ),
                Divider(color: semantic.border),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  value: _waterRemindersEnabled,
                  onChanged: (v) => setState(() => _waterRemindersEnabled = v),
                  title: Text(
                    'Safe Water-Window Alerts',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    'Nudges between meals outside the 30-min buffer',
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          AppCard(
            backgroundColor: semantic.completedSurface,
            borderColor: semantic.completedBorder,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.auto_awesome_outlined,
                      size: 18,
                      color: semantic.completedForeground,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Your Personalized Plan',
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: semantic.completedForeground,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _SummaryLine(
                  label: 'Daily Calories',
                  value: '$_effectiveCalories kcal across $_mealsPerDay meals',
                ),
                const SizedBox(height: 5),
                _SummaryLine(
                  label: 'First Meal',
                  value: TimeUtils.formatTimeOfDay(
                    _firstMealTime.hour,
                    _firstMealTime.minute,
                  ),
                ),
                const SizedBox(height: 5),
                _SummaryLine(
                  label: 'Hydration Goal',
                  value: '$_effectiveWaterMl ml / day',
                ),
                const SizedBox(height: 5),
                _SummaryLine(
                  label: 'Training',
                  value: _workoutEnabled
                      ? TimeUtils.formatWorkoutDaysSummary(
                          _workoutDays.toList(),
                        )
                      : 'Nutrition & Hydration focus',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  bool _matchesDays(Set<int> target) =>
      _workoutDays.length == target.length && _workoutDays.containsAll(target);

  Future<int?> _promptIntValue({
    required String title,
    required String label,
    required int initialValue,
    required int min,
    required int max,
  }) async {
    final controller = TextEditingController(text: initialValue.toString());
    final formKey = GlobalKey<FormState>();

    final result = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: controller,
            autofocus: true,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: InputDecoration(labelText: label),
            validator: (v) {
              final parsed = int.tryParse(v?.trim() ?? '');
              if (parsed == null || parsed < min || parsed > max) {
                return 'Enter between $min and $max';
              }
              return null;
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(null),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState?.validate() ?? false) {
                Navigator.of(ctx).pop(int.parse(controller.text.trim()));
              }
            },
            child: const Text('Apply'),
          ),
        ],
      ),
    );
    controller.dispose();
    return result;
  }
}

class _GoalOptionCard extends StatelessWidget {
  const _GoalOptionCard({
    required this.goal,
    required this.selected,
    required this.onTap,
  });

  final UserGoal goal;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;

    final IconData icon = switch (goal) {
      UserGoal.weightGain => Icons.trending_up_rounded,
      UserGoal.muscleBuild => Icons.fitness_center_rounded,
      UserGoal.consistency => Icons.schedule_rounded,
      UserGoal.custom => Icons.tune_rounded,
    };

    return AppCard(
      onTap: onTap,
      backgroundColor:
          selected ? semantic.completedSurface : theme.colorScheme.surface,
      borderColor: selected ? semantic.completedBorder : semantic.border,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: selected ? theme.colorScheme.primary : semantic.subtleFill,
              borderRadius: BorderRadius.circular(11),
              border: Border.all(
                color: selected ? theme.colorScheme.primary : semantic.border,
              ),
            ),
            child: Icon(
              icon,
              size: 19,
              color: selected
                  ? theme.colorScheme.onPrimary
                  : semantic.textSecondary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  goal.title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  goal.subtitle,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: semantic.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Icon(
            selected
                ? Icons.check_circle_rounded
                : Icons.radio_button_unchecked_rounded,
            size: 20,
            color: selected
                ? theme.colorScheme.primary
                : semantic.textSecondary.withValues(alpha: 0.5),
          ),
        ],
      ),
    );
  }
}

class _BinaryOptionCard extends StatelessWidget {
  const _BinaryOptionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;

    return AppCard(
      onTap: onTap,
      backgroundColor:
          selected ? semantic.completedSurface : theme.colorScheme.surface,
      borderColor: selected ? semantic.completedBorder : semantic.border,
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            size: 20,
            color: selected
                ? semantic.completedForeground
                : semantic.textSecondary,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(subtitle, style: theme.textTheme.bodySmall),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Icon(
            selected
                ? Icons.check_circle_rounded
                : Icons.radio_button_unchecked_rounded,
            size: 20,
            color: selected
                ? theme.colorScheme.primary
                : semantic.textSecondary.withValues(alpha: 0.5),
          ),
        ],
      ),
    );
  }
}

class _ChoiceChipPill extends StatelessWidget {
  const _ChoiceChipPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? semantic.completedSurface : semantic.subtleFill,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? semantic.completedBorder : semantic.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Text(
          label,
          style: theme.textTheme.labelMedium?.copyWith(
            fontWeight: FontWeight.w700,
            fontFeatures: const [FontFeature.tabularFigures()],
            color: selected
                ? semantic.completedForeground
                : theme.colorScheme.onSurface,
          ),
        ),
      ),
    );
  }
}

class _SummaryLine extends StatelessWidget {
  const _SummaryLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;
    return Row(
      children: [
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

class _MealCountTile extends StatelessWidget {
  const _MealCountTile({
    required this.topText,
    required this.bottomText,
    required this.selected,
    required this.onTap,
  });

  final String topText;
  final String bottomText;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: BoxDecoration(
          color: selected ? semantic.completedSurface : semantic.subtleFill,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? semantic.completedBorder : semantic.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Column(
          children: [
            Text(
              topText,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: selected
                    ? semantic.completedForeground
                    : theme.colorScheme.onSurface,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            Text(
              bottomText,
              style: theme.textTheme.labelSmall?.copyWith(
                fontSize: 10,
                color: selected
                    ? semantic.completedForeground
                    : semantic.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
