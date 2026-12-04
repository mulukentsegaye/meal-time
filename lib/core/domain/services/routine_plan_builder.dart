import 'dart:math' as math;

import 'package:meal_time/core/domain/models/progress_models.dart';
import 'package:meal_time/core/utils/time_utils.dart';

class PlannedMealSpec {
  const PlannedMealSpec({
    required this.title,
    required this.description,
    required this.calories,
    required this.hour,
    required this.minute,
    required this.notificationId,
  });

  final String title;
  final String description;
  final int calories;
  final int hour;
  final int minute;
  final int notificationId;
}

class PlannedHydrationWindowSpec {
  const PlannedHydrationWindowSpec({
    required this.label,
    required this.startHour,
    required this.startMinute,
    required this.endHour,
    required this.endMinute,
    required this.targetMl,
    required this.notificationId,
  });

  final String label;
  final int startHour;
  final int startMinute;
  final int endHour;
  final int endMinute;
  final int targetMl;
  final int notificationId;
}

class PlannedExerciseSpec {
  const PlannedExerciseSpec({
    required this.name,
    required this.targetSets,
    required this.targetReps,
    required this.notes,
  });

  final String name;
  final int targetSets;
  final String targetReps;
  final String notes;
}

/// Pure domain planner that derives personalized meals, safe hydration
/// windows, and starter workouts directly from onboarding choices.
abstract final class RoutinePlanBuilder {
  /// Suggests a personalized daily calorie target rounded to 50 kcal.
  static int suggestDailyCalories({
    required double heightCm,
    required double weightKg,
    required UserGoal goal,
  }) {
    final baseEstimate = (10 * weightKg + 6.25 * heightCm - 135) * 1.42;
    final raw = baseEstimate + goal.calorieOffset;
    final rounded = (raw / 50).round() * 50;
    return rounded.clamp(1600, 4200);
  }

  /// Suggests a personalized daily water target in ml rounded to 100 ml.
  static int suggestDailyWaterMl({required double weightKg}) {
    final raw = weightKg * 38;
    final rounded = (raw / 100).round() * 100;
    return rounded.clamp(2000, 4000);
  }

  /// Generates [input.mealsPerDay] evenly spaced meals summing exactly to
  /// [input.dailyCalorieTarget].
  static List<PlannedMealSpec> buildMeals(OnboardingInput input) {
    final blueprints = _mealBlueprintsForCount(input.mealsPerDay, input.goal);
    final startMinutes = input.firstMealHour * 60 + input.firstMealMinute;

    // Allocate calories proportionally rounded to 10 kcal, matching target sum.
    final rawCalories = <int>[];
    var allocated = 0;
    for (var i = 0; i < blueprints.length; i++) {
      final share = (input.dailyCalorieTarget * blueprints[i].ratio / 10).round() * 10;
      rawCalories.add(math.max(150, share));
      allocated += rawCalories.last;
    }
    final diff = input.dailyCalorieTarget - allocated;
    if (diff != 0 && rawCalories.isNotEmpty) {
      // Adjust the main lunch slot (or first slot) so the sum matches exactly.
      final adjustIdx = blueprints.length >= 3 ? (blueprints.length ~/ 2) : 0;
      rawCalories[adjustIdx] = math.max(150, rawCalories[adjustIdx] + diff);
    }

    final result = <PlannedMealSpec>[];
    for (var i = 0; i < blueprints.length; i++) {
      final bp = blueprints[i];
      final rawMins = startMinutes + bp.offsetMinutes;
      final clampedMins = rawMins.clamp(5 * 60, 23 * 60 + 30);
      final hour = clampedMins ~/ 60;
      final minute = clampedMins % 60;

      result.add(
        PlannedMealSpec(
          title: bp.title,
          description: bp.description,
          calories: rawCalories[i],
          hour: hour,
          minute: minute,
          notificationId: 1001 + i,
        ),
      );
    }
    return result;
  }

  /// Generates hydration windows outside the 30-min pre-meal buffer, summing
  /// exactly to [input.dailyWaterGoalMl].
  static List<PlannedHydrationWindowSpec> buildHydrationWindows(
    OnboardingInput input,
    List<PlannedMealSpec> meals,
  ) {
    final sortedMeals = [...meals]
      ..sort((a, b) => (a.hour * 60 + a.minute).compareTo(b.hour * 60 + b.minute));

    final candidateWindows = <({int start, int end, double weight})>[];

    // Morning hydration window 60–35 min before first meal.
    if (sortedMeals.isNotEmpty) {
      final firstMins = sortedMeals.first.hour * 60 + sortedMeals.first.minute;
      final morningStart = math.max(5 * 60 + 30, firstMins - 60);
      final morningEnd = math.max(morningStart + 20, firstMins - 35);
      candidateWindows.add((start: morningStart, end: morningEnd, weight: 0.16));
    }

    // Inter-meal safe windows ending at least 35 min before the next meal.
    for (var i = 0; i < sortedMeals.length - 1; i++) {
      final currentMins = sortedMeals[i].hour * 60 + sortedMeals[i].minute;
      final nextMins = sortedMeals[i + 1].hour * 60 + sortedMeals[i + 1].minute;
      final safeStart = currentMins + 35;
      final safeEnd = nextMins - 35;
      if (safeEnd - safeStart >= 30) {
        candidateWindows.add((
          start: safeStart,
          end: safeEnd,
          weight: (safeEnd - safeStart) >= 90 ? 0.24 : 0.18,
        ));
      }
    }

    if (candidateWindows.isEmpty) {
      candidateWindows.addAll([
        (start: 7 * 60, end: 7 * 60 + 30, weight: 0.25),
        (start: 10 * 60, end: 11 * 60, weight: 0.25),
        (start: 15 * 60, end: 16 * 60, weight: 0.25),
        (start: 20 * 60, end: 20 * 60 + 45, weight: 0.25),
      ]);
    }

    final totalWeight =
        candidateWindows.fold<double>(0, (sum, w) => sum + w.weight);
    final rawTargets = <int>[];
    var allocated = 0;
    for (final w in candidateWindows) {
      final ml = ((input.dailyWaterGoalMl * (w.weight / totalWeight)) / 50)
              .round() *
          50;
      rawTargets.add(math.max(150, ml));
      allocated += rawTargets.last;
    }
    final diff = input.dailyWaterGoalMl - allocated;
    if (diff != 0 && rawTargets.isNotEmpty) {
      rawTargets[0] = math.max(150, rawTargets[0] + diff);
    }

    final windows = <PlannedHydrationWindowSpec>[];
    for (var i = 0; i < candidateWindows.length; i++) {
      final w = candidateWindows[i];
      final sh = w.start ~/ 60;
      final sm = w.start % 60;
      final eh = w.end ~/ 60;
      final em = w.end % 60;
      final label = w.end - w.start <= 30
          ? TimeUtils.formatTimeOfDay(sh, sm)
          : '${TimeUtils.formatTimeOfDay(sh, sm)}–${TimeUtils.formatTimeOfDay(eh, em)}';
      windows.add(
        PlannedHydrationWindowSpec(
          label: label,
          startHour: sh,
          startMinute: sm,
          endHour: eh,
          endMinute: em,
          targetMl: rawTargets[i],
          notificationId: 2001 + i,
        ),
      );
    }
    return windows;
  }

  /// Beginner bodyweight + backpack home strength exercises.
  static List<PlannedExerciseSpec> beginnerWorkoutExercises() {
    return const [
      PlannedExerciseSpec(
        name: 'Incline Chair Pushups',
        targetSets: 3,
        targetReps: '6–8 reps',
        notes: 'Hands on sturdy chair edge, controlled chest lower',
      ),
      PlannedExerciseSpec(
        name: 'Knee Pushups',
        targetSets: 2,
        targetReps: '5–8 reps',
        notes: 'Core braced, elbows ~45° from torso',
      ),
      PlannedExerciseSpec(
        name: 'Chair-Tap Squats',
        targetSets: 3,
        targetReps: '10–12 reps',
        notes: 'Light tap onto chair seat, drive through heels',
      ),
      PlannedExerciseSpec(
        name: 'Floor Glute Bridges',
        targetSets: 3,
        targetReps: '12 reps',
        notes: 'Pause 1 second at top, squeeze glutes',
      ),
      PlannedExerciseSpec(
        name: 'Chair Tricep Dips',
        targetSets: 2,
        targetReps: '6–8 reps',
        notes: 'Keep hips close to chair, knees slightly bent',
      ),
      PlannedExerciseSpec(
        name: 'Loaded Backpack Bicep Curls',
        targetSets: 3,
        targetReps: '10 reps/arm',
        notes: 'Add books or water bottles for steady resistance',
      ),
    ];
  }

  static List<({String title, String description, double ratio, int offsetMinutes})>
      _mealBlueprintsForCount(int count, UserGoal goal) {
    final surplusFocus = goal != UserGoal.consistency;
    final clamped = count.clamp(1, 8);
    switch (clamped) {
      case 1:
        return [
          (
            title: 'Main Meal',
            description: 'Complete nutrient-dense daily meal with protein, carbs & healthy fats',
            ratio: 1.0,
            offsetMinutes: 0,
          ),
        ];
      case 2:
        return [
          (
            title: 'First Meal',
            description: surplusFocus
                ? 'Hearty protein + whole grains + fruit & nut butter'
                : 'Balanced plate with protein, complex carbs & fruit',
            ratio: 0.48,
            offsetMinutes: 0,
          ),
          (
            title: 'Second Meal',
            description: surplusFocus
                ? 'Generous evening meal with protein, rice/potatoes & healthy fats'
                : 'Satisfying evening plate with protein, carbs & vegetables',
            ratio: 0.52,
            offsetMinutes: 360,
          ),
        ];
      case 3:
        return [
          (
            title: 'Breakfast',
            description: surplusFocus
                ? 'Eggs or yogurt + oats/toast + fruit & nut butter'
                : 'Protein-rich breakfast with whole grains and fruit',
            ratio: 0.32,
            offsetMinutes: 0,
          ),
          (
            title: 'Lunch',
            description: surplusFocus
                ? 'Generous rice/grain bowl with protein, legumes & healthy fats'
                : 'Balanced plate with lean protein, carbs, and vegetables',
            ratio: 0.36,
            offsetMinutes: 300,
          ),
          (
            title: 'Dinner',
            description: surplusFocus
                ? 'Hearty evening meal with protein, potatoes/rice & olive oil'
                : 'Satisfying protein + complex carbs + cooked vegetables',
            ratio: 0.32,
            offsetMinutes: 630,
          ),
        ];
      case 4:
        return [
          (
            title: 'Breakfast',
            description: surplusFocus
                ? 'Eggs or oats + toast with nut butter + banana'
                : 'Protein-rich breakfast with whole grains and fruit',
            ratio: 0.28,
            offsetMinutes: 0,
          ),
          (
            title: 'Lunch',
            description:
                'Full balanced plate with protein, rice/grains & legumes',
            ratio: 0.32,
            offsetMinutes: 270,
          ),
          (
            title: 'Afternoon Snack',
            description: surplusFocus
                ? 'Toast + peanut butter + fruit (or smoothie / trail mix)'
                : 'Fruit with yogurt, nuts, or whole-grain toast',
            ratio: 0.15,
            offsetMinutes: 480,
          ),
          (
            title: 'Dinner',
            description:
                'Protein + starchy carbs (rice, pasta, or potatoes) + veggies',
            ratio: 0.25,
            offsetMinutes: 660,
          ),
        ];
      case 5:
        return [
          (
            title: 'Breakfast',
            description: 'Oats or eggs + whole-grain toast + fruit',
            ratio: 0.25,
            offsetMinutes: 0,
          ),
          (
            title: 'Morning Snack',
            description: '2 boiled/scrambled eggs + toast (or Greek yogurt & nuts)',
            ratio: 0.13,
            offsetMinutes: 150,
          ),
          (
            title: 'Lunch',
            description: 'Main protein + rice/grains or flatbread + legumes',
            ratio: 0.26,
            offsetMinutes: 300,
          ),
          (
            title: 'Afternoon Snack',
            description: 'Toast with nut butter + banana (or shake)',
            ratio: 0.14,
            offsetMinutes: 480,
          ),
          (
            title: 'Dinner',
            description: 'Hearty dinner with protein, potatoes/rice & veggies',
            ratio: 0.22,
            offsetMinutes: 660,
          ),
        ];
      case 6:
        return [
          (
            title: 'Breakfast',
            description: 'Hearty breakfast + fruit + 1–2 tbsp nut butter',
            ratio: 0.22,
            offsetMinutes: 0,
          ),
          (
            title: 'Morning Snack',
            description: '2 boiled/fried eggs + toast (or yogurt & nuts)',
            ratio: 0.12,
            offsetMinutes: 150,
          ),
          (
            title: 'Lunch',
            description: 'Main plate with protein, grains/flatbread & thick sauce/legumes',
            ratio: 0.22,
            offsetMinutes: 300,
          ),
          (
            title: 'Afternoon Snack',
            description: '2 slices bread + 2 tbsp nut butter + 1 banana',
            ratio: 0.16,
            offsetMinutes: 480,
          ),
          (
            title: 'Dinner',
            description: 'Evening plate with protein, rice/potatoes & vegetables',
            ratio: 0.18,
            offsetMinutes: 660,
          ),
          (
            title: 'Pre-Sleep Snack',
            description: 'Light calorie boost 30–45 min before bed (toast + nut butter or milk)',
            ratio: 0.10,
            offsetMinutes: 810,
          ),
        ];
      default:
        // 7 or 8 evenly spaced meals across an ~13.5 hour awake window.
        final labels = [
          'Breakfast',
          'Morning Snack',
          'Mid-Day Meal',
          'Lunch',
          'Afternoon Snack',
          'Pre-Dinner Bite',
          'Dinner',
          'Pre-Sleep Snack',
        ];
        final stepMins = 810 ~/ (clamped - 1);
        final ratio = 1.0 / clamped;
        return List.generate(clamped, (i) {
          final isMain = i == 0 || i == clamped ~/ 2 || i == clamped - 2;
          return (
            title: labels[i],
            description: isMain
                ? 'Balanced meal with protein, complex carbs & healthy fats'
                : 'Light snack or shake to keep steady daily energy',
            ratio: ratio,
            offsetMinutes: i * stepMins,
          );
        });
    }
  }
}
