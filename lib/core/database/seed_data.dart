import 'package:drift/drift.dart';
import 'package:meal_time/core/database/app_database.dart';
import 'package:uuid/uuid.dart';

/// Deterministic first-launch seed definitions and reset helpers.
abstract final class SeedData {
  static const _uuid = Uuid();

  static const int dailyWaterGoalMl = 3300;

  static Future<void> seedInitialDataIfEmpty(AppDatabase db) async {
    final existingProfiles = await db.select(db.userProfiles).get();
    if (existingProfiles.isEmpty) {
      await _insertDefaultProfileAndStartingWeight(db);
    }

    final existingMeals = await db.select(db.mealTemplates).get();
    if (existingMeals.isEmpty) {
      await insertDefaultMealTemplates(db);
    }

    final existingWindows = await db.select(db.hydrationWindows).get();
    if (existingWindows.isEmpty) {
      await insertDefaultHydrationWindows(db);
    }

    final existingExercises = await db.select(db.workoutExercises).get();
    if (existingExercises.isEmpty) {
      await insertDefaultWorkoutExercises(db);
    }
  }

  static Future<void> _insertDefaultProfileAndStartingWeight(
    AppDatabase db,
  ) async {
    final now = DateTime.now();
    await db.into(db.userProfiles).insert(
          UserProfilesCompanion.insert(
            id: _uuid.v4(),
            createdAt: now,
            updatedAt: now,
            heightCm: const Value(185.0),
            startingWeightKg: const Value(53.0),
            caloriePhase: const Value('week4'),
            customCalorieTarget: const Value(2900),
            isDarkMode: const Value(false),
            waterRemindersEnabled: const Value(false),
            permissionBannerDismissed: const Value(false),
          ),
        );

    final existingWeights = await db.select(db.weightEntries).get();
    if (existingWeights.isEmpty) {
      await db.into(db.weightEntries).insert(
            WeightEntriesCompanion.insert(
              id: _uuid.v4(),
              createdAt: now,
              updatedAt: now,
              weightKg: 53.0,
              recordedAt: DateTime(now.year, now.month, now.day, 8, 0),
              note: const Value('Baseline weigh-in'),
            ),
          );
    }
  }

  static Future<void> insertDefaultMealTemplates(AppDatabase db) async {
    final now = DateTime.now();
    final defaults = [
      (
        title: 'Breakfast (Cafe + Dorm)',
        description:
            'Bread with firfir + 1 banana + 1 slice bread & 2 tbsp peanut butter',
        calories: 650,
        hour: 8,
        minute: 0,
        notifId: 1001,
      ),
      (
        title: 'Morning Snack',
        description: '2 boiled/fried eggs + 1 slice bread (or potato sandwich)',
        calories: 350,
        hour: 10,
        minute: 30,
        notifId: 1002,
      ),
      (
        title: 'Lunch (Cafe)',
        description:
            'Injera with shiro, misir, or ater (prioritize thick wot)',
        calories: 550,
        hour: 13,
        minute: 0,
        notifId: 1003,
      ),
      (
        title: 'Afternoon Snack',
        description: '2 slices bread + 2 tbsp peanut butter + 1 banana',
        calories: 500,
        hour: 16,
        minute: 0,
        notifId: 1004,
      ),
      (
        title: 'Dinner',
        description: 'Cafe injera with wot (or rice/potatoes + 2 eggs)',
        calories: 550,
        hour: 19,
        minute: 0,
        notifId: 1005,
      ),
      (
        title: 'Pre-Sleep Snack',
        description:
            '1 slice bread + 1.5 tbsp peanut butter + 1 boiled egg (30–45 min before bed)',
        calories: 300,
        hour: 21,
        minute: 30,
        notifId: 1006,
      ),
    ];

    await db.batch((batch) {
      for (var i = 0; i < defaults.length; i++) {
        final item = defaults[i];
        batch.insert(
          db.mealTemplates,
          MealTemplatesCompanion.insert(
            id: _uuid.v4(),
            createdAt: now,
            updatedAt: now,
            title: item.title,
            description: item.description,
            calories: item.calories,
            hour: item.hour,
            minute: item.minute,
            reminderEnabled: const Value(true),
            notificationId: item.notifId,
            sortOrder: Value(i),
          ),
        );
      }
    });
  }

  static Future<void> insertDefaultHydrationWindows(AppDatabase db) async {
    final now = DateTime.now();
    final windows = [
      (
        label: '07:00 AM',
        sh: 7,
        sm: 0,
        eh: 7,
        em: 30,
        ml: 500,
        notifId: 2001,
      ),
      (
        label: '09:00–10:00 AM',
        sh: 9,
        sm: 0,
        eh: 10,
        em: 0,
        ml: 600,
        notifId: 2002,
      ),
      (
        label: '11:30 AM–12:30 PM',
        sh: 11,
        sm: 30,
        eh: 12,
        em: 30,
        ml: 600,
        notifId: 2003,
      ),
      (
        label: '02:00–03:30 PM',
        sh: 14,
        sm: 0,
        eh: 15,
        em: 30,
        ml: 800,
        notifId: 2004,
      ),
      (
        label: '05:00–06:30 PM',
        sh: 17,
        sm: 0,
        eh: 18,
        em: 30,
        ml: 500,
        notifId: 2005,
      ),
      (
        label: '08:00–09:00 PM',
        sh: 20,
        sm: 0,
        eh: 21,
        em: 0,
        ml: 300,
        notifId: 2006,
      ),
    ];

    await db.batch((batch) {
      for (var i = 0; i < windows.length; i++) {
        final w = windows[i];
        batch.insert(
          db.hydrationWindows,
          HydrationWindowsCompanion.insert(
            id: _uuid.v4(),
            createdAt: now,
            updatedAt: now,
            label: w.label,
            startHour: w.sh,
            startMinute: w.sm,
            endHour: w.eh,
            endMinute: w.em,
            targetMl: w.ml,
            reminderEnabled: const Value(true),
            notificationId: w.notifId,
            sortOrder: Value(i),
          ),
        );
      }
    });
  }

  static Future<void> insertDefaultWorkoutExercises(AppDatabase db) async {
    final now = DateTime.now();
    final exercises = [
      (
        name: 'Incline Chair Pushups',
        sets: 3,
        reps: '6–8 reps',
        notes: 'Hands on sturdy chair edge, controlled chest lower',
      ),
      (
        name: 'Knee Pushups',
        sets: 2,
        reps: '5–8 reps',
        notes: 'Core braced, elbows ~45° from torso',
      ),
      (
        name: 'Chair-Tap Squats',
        sets: 3,
        reps: '10–12 reps',
        notes: 'Light tap onto chair seat, drive through heels',
      ),
      (
        name: 'Floor Glute Bridges',
        sets: 3,
        reps: '12 reps',
        notes: 'Pause 1 second at top, squeeze glutes',
      ),
      (
        name: 'Chair Tricep Dips',
        sets: 2,
        reps: '6–8 reps',
        notes: 'Keep hips close to chair, knees slightly bent',
      ),
      (
        name: 'Loaded Backpack Bicep Curls',
        sets: 3,
        reps: '10 reps/arm',
        notes: 'Add books/water bottles for steady resistance',
      ),
    ];

    await db.batch((batch) {
      for (var i = 0; i < exercises.length; i++) {
        final e = exercises[i];
        batch.insert(
          db.workoutExercises,
          WorkoutExercisesCompanion.insert(
            id: _uuid.v4(),
            createdAt: now,
            updatedAt: now,
            name: e.name,
            targetSets: e.sets,
            targetReps: e.reps,
            notes: Value(e.notes),
            sortOrder: Value(i),
          ),
        );
      }
    });
  }
}
