import 'dart:async';

import 'package:drift/drift.dart';
import 'package:meal_time/core/database/app_database.dart';
import 'package:meal_time/core/domain/models/progress_models.dart';
import 'package:meal_time/core/domain/repositories/weight_repository.dart';
import 'package:meal_time/core/domain/services/routine_plan_builder.dart';
import 'package:meal_time/core/utils/time_utils.dart';
import 'package:uuid/uuid.dart';

class DriftWeightRepository implements WeightRepository {
  DriftWeightRepository(this._db);

  final AppDatabase _db;
  static const _uuid = Uuid();

  @override
  Stream<UserProfileModel?> watchProfile() {
    final query = _db.select(_db.userProfiles)
      ..where((t) => t.isDeleted.equals(false))
      ..limit(1);
    return query.watchSingleOrNull().map(
          (row) => row == null ? null : _mapProfile(row),
        );
  }

  @override
  Future<UserProfileModel?> getProfile() async {
    final row = await (_db.select(_db.userProfiles)
          ..where((t) => t.isDeleted.equals(false))
          ..limit(1))
        .getSingleOrNull();
    return row == null ? null : _mapProfile(row);
  }

  @override
  Future<UserProfileModel> completeOnboarding(
    OnboardingInput input, {
    required String todayDateKey,
  }) async {
    final now = DateTime.now();
    return _db.transaction(() async {
      final existingProfile = await (_db.select(_db.userProfiles)
            ..where((t) => t.isDeleted.equals(false))
            ..limit(1))
          .getSingleOrNull();

      final preserveDarkMode = existingProfile?.isDarkMode ?? false;
      final preservePermDismissed =
          existingProfile?.permissionBannerDismissed ?? false;

      if (existingProfile != null) {
        await (_db.update(_db.userProfiles)
              ..where((t) => t.id.equals(existingProfile.id)))
            .write(
          UserProfilesCompanion(
            heightCm: Value(input.heightCm),
            startingWeightKg: Value(input.weightKg),
            goalType: Value(input.goal.key),
            dailyWaterGoalMl: Value(input.dailyWaterGoalMl),
            firstMealHour: Value(input.firstMealHour),
            firstMealMinute: Value(input.firstMealMinute),
            mealsPerDay: Value(input.mealsPerDay),
            caloriePhase: const Value('week4'),
            customCalorieTarget: Value(input.dailyCalorieTarget),
            workoutEnabled: Value(input.workoutEnabled),
            workoutDays: Value(
              (input.workoutDays.toSet().toList()..sort()).join(','),
            ),
            mealRemindersEnabled: Value(input.mealRemindersEnabled),
            waterRemindersEnabled: Value(input.waterRemindersEnabled),
            isDarkMode: Value(preserveDarkMode),
            permissionBannerDismissed: Value(preservePermDismissed),
            onboardingCompleted: const Value(true),
            updatedAt: Value(now),
            isSynced: const Value(false),
          ),
        );
      } else {
        await _db.into(_db.userProfiles).insert(
              UserProfilesCompanion.insert(
                id: _uuid.v4(),
                createdAt: now,
                updatedAt: now,
                heightCm: input.heightCm,
                startingWeightKg: input.weightKg,
                goalType: Value(input.goal.key),
                dailyWaterGoalMl: Value(input.dailyWaterGoalMl),
                firstMealHour: Value(input.firstMealHour),
                firstMealMinute: Value(input.firstMealMinute),
                mealsPerDay: Value(input.mealsPerDay),
                caloriePhase: const Value('week4'),
                customCalorieTarget: input.dailyCalorieTarget,
                workoutEnabled: Value(input.workoutEnabled),
                workoutDays: Value(
                  (input.workoutDays.toSet().toList()..sort()).join(','),
                ),
                mealRemindersEnabled: Value(input.mealRemindersEnabled),
                isDarkMode: Value(preserveDarkMode),
                waterRemindersEnabled: Value(input.waterRemindersEnabled),
                permissionBannerDismissed: Value(preservePermDismissed),
                onboardingCompleted: const Value(true),
              ),
            );
      }

      // Seed initial weigh-in only if user has no active weight history yet.
      final existingWeights = await (_db.select(_db.weightEntries)
            ..where((t) => t.isDeleted.equals(false))
            ..limit(1))
          .get();
      if (existingWeights.isEmpty) {
        await _db.into(_db.weightEntries).insert(
              WeightEntriesCompanion.insert(
                id: _uuid.v4(),
                createdAt: now,
                updatedAt: now,
                weightKg: input.weightKg,
                recordedAt: DateTime(now.year, now.month, now.day, 8, 0),
                note: const Value('Starting weigh-in'),
              ),
            );
      }

      // Replace meal templates & today's logs with personalized schedule.
      await (_db.update(_db.mealTemplates)
            ..where((t) => t.isDeleted.equals(false)))
          .write(
        MealTemplatesCompanion(
          isDeleted: const Value(true),
          updatedAt: Value(now),
          isSynced: const Value(false),
        ),
      );
      await (_db.update(_db.dailyMealLogs)
            ..where((t) =>
                t.dateKey.equals(todayDateKey) & t.isDeleted.equals(false)))
          .write(
        DailyMealLogsCompanion(
          isDeleted: const Value(true),
          updatedAt: Value(now),
          isSynced: const Value(false),
        ),
      );

      final plannedMeals = RoutinePlanBuilder.buildMeals(input);
      await _db.batch((batch) {
        for (var i = 0; i < plannedMeals.length; i++) {
          final meal = plannedMeals[i];
          final templateId = _uuid.v4();
          batch.insert(
            _db.mealTemplates,
            MealTemplatesCompanion.insert(
              id: templateId,
              createdAt: now,
              updatedAt: now,
              title: meal.title,
              description: meal.description,
              calories: meal.calories,
              hour: meal.hour,
              minute: meal.minute,
              reminderEnabled: Value(input.mealRemindersEnabled),
              notificationId: meal.notificationId,
              sortOrder: Value(i),
            ),
          );
          batch.insert(
            _db.dailyMealLogs,
            DailyMealLogsCompanion.insert(
              id: _uuid.v4(),
              createdAt: now,
              updatedAt: now,
              dateKey: todayDateKey,
              templateId: Value(templateId),
              title: meal.title,
              description: meal.description,
              calories: meal.calories,
              hour: meal.hour,
              minute: meal.minute,
              reminderEnabled: Value(input.mealRemindersEnabled),
              notificationId: meal.notificationId,
              isCompleted: const Value(false),
              isCustomForDay: const Value(false),
              sortOrder: Value(i),
            ),
          );
        }
      });

      // Replace hydration windows with safe windows spaced around user meals.
      await (_db.update(_db.hydrationWindows)
            ..where((t) => t.isDeleted.equals(false)))
          .write(
        HydrationWindowsCompanion(
          isDeleted: const Value(true),
          updatedAt: Value(now),
          isSynced: const Value(false),
        ),
      );

      final plannedWindows =
          RoutinePlanBuilder.buildHydrationWindows(input, plannedMeals);
      await _db.batch((batch) {
        for (var i = 0; i < plannedWindows.length; i++) {
          final w = plannedWindows[i];
          batch.insert(
            _db.hydrationWindows,
            HydrationWindowsCompanion.insert(
              id: _uuid.v4(),
              createdAt: now,
              updatedAt: now,
              label: w.label,
              startHour: w.startHour,
              startMinute: w.startMinute,
              endHour: w.endHour,
              endMinute: w.endMinute,
              targetMl: w.targetMl,
              reminderEnabled: const Value(true),
              notificationId: w.notificationId,
              sortOrder: Value(i),
            ),
          );
        }
      });

      // Seed starter home workout exercises if enabled and none exist yet.
      if (input.workoutEnabled) {
        final activeExercises = await (_db.select(_db.workoutExercises)
              ..where((t) => t.isDeleted.equals(false))
              ..limit(1))
            .get();
        if (activeExercises.isEmpty) {
          final starterExercises =
              RoutinePlanBuilder.beginnerWorkoutExercises();
          await _db.batch((batch) {
            for (var i = 0; i < starterExercises.length; i++) {
              final ex = starterExercises[i];
              batch.insert(
                _db.workoutExercises,
                WorkoutExercisesCompanion.insert(
                  id: _uuid.v4(),
                  createdAt: now,
                  updatedAt: now,
                  name: ex.name,
                  targetSets: ex.targetSets,
                  targetReps: ex.targetReps,
                  notes: Value(ex.notes),
                  sortOrder: Value(i),
                ),
              );
            }
          });
        }
      }

      final saved = await (_db.select(_db.userProfiles)
            ..where((t) => t.isDeleted.equals(false))
            ..limit(1))
          .getSingle();
      return _mapProfile(saved);
    });
  }

  @override
  Future<void> reopenOnboarding() async {
    final profile = await getProfile();
    if (profile == null) return;
    final now = DateTime.now();
    await (_db.update(_db.userProfiles)..where((t) => t.id.equals(profile.id)))
        .write(
      UserProfilesCompanion(
        onboardingCompleted: const Value(false),
        updatedAt: Value(now),
        isSynced: const Value(false),
      ),
    );
  }

  @override
  Future<void> updateProfileStats({
    required double heightCm,
    required double startingWeightKg,
  }) async {
    final profile = await getProfile();
    if (profile == null) return;
    final now = DateTime.now();
    await (_db.update(_db.userProfiles)..where((t) => t.id.equals(profile.id)))
        .write(
      UserProfilesCompanion(
        heightCm: Value(heightCm),
        startingWeightKg: Value(startingWeightKg),
        updatedAt: Value(now),
        isSynced: const Value(false),
      ),
    );
  }

  @override
  Future<void> updateWaterGoal(int dailyWaterGoalMl) async {
    final profile = await getProfile();
    if (profile == null) return;
    final now = DateTime.now();
    await (_db.update(_db.userProfiles)..where((t) => t.id.equals(profile.id)))
        .write(
      UserProfilesCompanion(
        dailyWaterGoalMl: Value(dailyWaterGoalMl),
        updatedAt: Value(now),
        isSynced: const Value(false),
      ),
    );
  }

  @override
  Future<void> setWorkoutEnabled(bool enabled) async {
    final profile = await getProfile();
    if (profile == null) return;
    final now = DateTime.now();
    await (_db.update(_db.userProfiles)..where((t) => t.id.equals(profile.id)))
        .write(
      UserProfilesCompanion(
        workoutEnabled: Value(enabled),
        updatedAt: Value(now),
        isSynced: const Value(false),
      ),
    );
  }

  @override
  Future<void> updateWorkoutDays(List<int> workoutDays) async {
    final profile = await getProfile();
    if (profile == null) return;
    final clean = workoutDays.where((d) => d >= 1 && d <= 7).toSet().toList()
      ..sort();
    final now = DateTime.now();
    await (_db.update(_db.userProfiles)..where((t) => t.id.equals(profile.id)))
        .write(
      UserProfilesCompanion(
        workoutDays: Value(clean.join(',')),
        updatedAt: Value(now),
        isSynced: const Value(false),
      ),
    );
  }

  @override
  Future<void> updateCaloriePhase({
    required CaloriePhase phase,
    int? customCalories,
  }) async {
    final profile = await getProfile();
    if (profile == null) return;
    final now = DateTime.now();
    await (_db.update(_db.userProfiles)..where((t) => t.id.equals(profile.id)))
        .write(
      UserProfilesCompanion(
        caloriePhase: Value(phase.key),
        customCalorieTarget: customCalories != null
            ? Value(customCalories)
            : const Value.absent(),
        updatedAt: Value(now),
        isSynced: const Value(false),
      ),
    );
  }

  @override
  Future<void> setDarkMode(bool isDarkMode) async {
    final profile = await getProfile();
    if (profile == null) return;
    final now = DateTime.now();
    await (_db.update(_db.userProfiles)..where((t) => t.id.equals(profile.id)))
        .write(
      UserProfilesCompanion(
        isDarkMode: Value(isDarkMode),
        updatedAt: Value(now),
        isSynced: const Value(false),
      ),
    );
  }

  @override
  Future<void> setWaterRemindersEnabled(bool enabled) async {
    final profile = await getProfile();
    if (profile == null) return;
    final now = DateTime.now();
    await (_db.update(_db.userProfiles)..where((t) => t.id.equals(profile.id)))
        .write(
      UserProfilesCompanion(
        waterRemindersEnabled: Value(enabled),
        updatedAt: Value(now),
        isSynced: const Value(false),
      ),
    );
  }

  @override
  Future<void> setPermissionBannerDismissed(bool dismissed) async {
    final profile = await getProfile();
    if (profile == null) return;
    final now = DateTime.now();
    await (_db.update(_db.userProfiles)..where((t) => t.id.equals(profile.id)))
        .write(
      UserProfilesCompanion(
        permissionBannerDismissed: Value(dismissed),
        updatedAt: Value(now),
        isSynced: const Value(false),
      ),
    );
  }

  @override
  Stream<List<WeightEntryModel>> watchWeightEntries() {
    final query = _db.select(_db.weightEntries)
      ..where((t) => t.isDeleted.equals(false))
      ..orderBy([
        (t) => OrderingTerm.asc(t.recordedAt),
        (t) => OrderingTerm.asc(t.createdAt),
      ]);
    return query.watch().map((rows) => rows.map(_mapWeight).toList());
  }

  @override
  Future<void> addWeightEntry({
    required double weightKg,
    required DateTime recordedAt,
    String? note,
  }) async {
    final now = DateTime.now();
    await _db.into(_db.weightEntries).insert(
          WeightEntriesCompanion.insert(
            id: _uuid.v4(),
            createdAt: now,
            updatedAt: now,
            weightKg: weightKg,
            recordedAt: recordedAt,
            note: Value(note?.trim().isEmpty == true ? null : note?.trim()),
          ),
        );
  }

  @override
  Future<void> updateWeightEntry({
    required String id,
    required double weightKg,
    required DateTime recordedAt,
    String? note,
  }) async {
    final now = DateTime.now();
    await (_db.update(_db.weightEntries)..where((t) => t.id.equals(id))).write(
      WeightEntriesCompanion(
        weightKg: Value(weightKg),
        recordedAt: Value(recordedAt),
        note: Value(note?.trim().isEmpty == true ? null : note?.trim()),
        updatedAt: Value(now),
        isSynced: const Value(false),
      ),
    );
  }

  @override
  Future<void> softDeleteWeightEntry(String entryId) async {
    final now = DateTime.now();
    await (_db.update(_db.weightEntries)..where((t) => t.id.equals(entryId)))
        .write(
      WeightEntriesCompanion(
        isDeleted: const Value(true),
        updatedAt: Value(now),
        isSynced: const Value(false),
      ),
    );
  }

  @override
  Stream<ConsistencySummary> watchConsistencySummary(DateTime anchorDate) {
    final mealsStream = (_db.select(_db.dailyMealLogs)
          ..where((t) => t.isDeleted.equals(false)))
        .watch();
    final waterStream = (_db.select(_db.hydrationLogs)
          ..where((t) => t.isDeleted.equals(false)))
        .watch();

    return Stream.multi((controller) {
      List<DailyMealLogRow>? latestMeals;
      List<HydrationLogRow>? latestWater;

      void emitIfReady() {
        final meals = latestMeals;
        final water = latestWater;
        if (meals == null || water == null) return;
        controller.add(_computeConsistency(anchorDate, meals, water));
      }

      final sub1 = mealsStream.listen(
        (data) {
          latestMeals = data;
          emitIfReady();
        },
        onError: controller.addError,
      );
      final sub2 = waterStream.listen(
        (data) {
          latestWater = data;
          emitIfReady();
        },
        onError: controller.addError,
      );

      controller.onCancel = () async {
        await sub1.cancel();
        await sub2.cancel();
      };
    });
  }

  ConsistencySummary _computeConsistency(
    DateTime anchorDate,
    List<DailyMealLogRow> mealRows,
    List<HydrationLogRow> waterRows,
  ) {
    final mealsByDay = <String, List<DailyMealLogRow>>{};
    for (final row in mealRows) {
      mealsByDay.putIfAbsent(row.dateKey, () => []).add(row);
    }

    final waterByDay = <String, int>{};
    for (final row in waterRows) {
      waterByDay[row.dateKey] = (waterByDay[row.dateKey] ?? 0) + row.amountMl;
    }

    DayConsistency evaluateDay(DateTime date) {
      final key = TimeUtils.toDateKey(date);
      final meals = mealsByDay[key] ?? const [];
      final completedMeals = meals.where((m) => m.isCompleted).length;
      final totalMeals = meals.length;
      final completedCalories = meals
          .where((m) => m.isCompleted)
          .fold<int>(0, (sum, m) => sum + m.calories);
      final waterMl = waterByDay[key] ?? 0;

      final ConsistencyLevel level;
      if (totalMeals > 0 && (completedMeals / totalMeals) >= 0.75) {
        level = ConsistencyLevel.complete;
      } else if (completedMeals > 0 || waterMl > 0) {
        level = ConsistencyLevel.partial;
      } else {
        level = ConsistencyLevel.empty;
      }

      return DayConsistency(
        dateKey: key,
        date: date,
        completedMeals: completedMeals,
        totalMeals: totalMeals,
        completedCalories: completedCalories,
        waterMl: waterMl,
        level: level,
      );
    }

    final today = DateTime(anchorDate.year, anchorDate.month, anchorDate.day);
    final lastSevenDays = List.generate(7, (index) {
      final day = today.subtract(Duration(days: 6 - index));
      return evaluateDay(day);
    });

    var streak = 0;
    final todayConsistency = evaluateDay(today);
    var cursor = today.subtract(const Duration(days: 1));
    if (todayConsistency.isComplete) {
      streak = 1;
    }

    while (true) {
      final key = TimeUtils.toDateKey(cursor);
      if (!mealsByDay.containsKey(key)) break;
      final summary = evaluateDay(cursor);
      if (!summary.isComplete) break;
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }

    return ConsistencySummary(
      lastSevenDays: lastSevenDays,
      currentStreak: streak,
    );
  }

  UserProfileModel _mapProfile(UserProfileRow row) {
    return UserProfileModel(
      id: row.id,
      heightCm: row.heightCm,
      startingWeightKg: row.startingWeightKg,
      goalType: UserGoal.fromKey(row.goalType),
      dailyWaterGoalMl: row.dailyWaterGoalMl,
      firstMealHour: row.firstMealHour,
      firstMealMinute: row.firstMealMinute,
      mealsPerDay: row.mealsPerDay,
      caloriePhase: CaloriePhase.fromKey(row.caloriePhase),
      customCalorieTarget: row.customCalorieTarget,
      workoutEnabled: row.workoutEnabled,
      workoutDays: TimeUtils.parseWorkoutDays(row.workoutDays),
      mealRemindersEnabled: row.mealRemindersEnabled,
      isDarkMode: row.isDarkMode,
      waterRemindersEnabled: row.waterRemindersEnabled,
      permissionBannerDismissed: row.permissionBannerDismissed,
      onboardingCompleted: row.onboardingCompleted,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
      isDeleted: row.isDeleted,
      isSynced: row.isSynced,
    );
  }

  WeightEntryModel _mapWeight(WeightEntryRow row) {
    return WeightEntryModel(
      id: row.id,
      weightKg: row.weightKg,
      recordedAt: row.recordedAt,
      note: row.note,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
      isDeleted: row.isDeleted,
      isSynced: row.isSynced,
    );
  }
}
