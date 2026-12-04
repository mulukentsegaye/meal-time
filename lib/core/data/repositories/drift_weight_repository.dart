import 'dart:async';

import 'package:drift/drift.dart';
import 'package:meal_time/core/database/app_database.dart';
import 'package:meal_time/core/domain/models/progress_models.dart';
import 'package:meal_time/core/domain/repositories/weight_repository.dart';
import 'package:meal_time/core/utils/time_utils.dart';
import 'package:uuid/uuid.dart';

class DriftWeightRepository implements WeightRepository {
  DriftWeightRepository(this._db);

  final AppDatabase _db;
  static const _uuid = Uuid();

  @override
  Stream<UserProfileModel> watchProfile() {
    final query = _db.select(_db.userProfiles)
      ..where((t) => t.isDeleted.equals(false))
      ..limit(1);
    return query.watchSingleOrNull().asyncMap((row) async {
      if (row != null) return _mapProfile(row);
      return getProfile();
    });
  }

  @override
  Future<UserProfileModel> getProfile() async {
    final row = await (_db.select(_db.userProfiles)
          ..where((t) => t.isDeleted.equals(false))
          ..limit(1))
        .getSingleOrNull();
    if (row != null) return _mapProfile(row);

    final now = DateTime.now();
    final id = _uuid.v4();
    await _db.into(_db.userProfiles).insert(
          UserProfilesCompanion.insert(
            id: id,
            createdAt: now,
            updatedAt: now,
          ),
        );
    final created = await (_db.select(_db.userProfiles)
          ..where((t) => t.id.equals(id)))
        .getSingle();
    return _mapProfile(created);
  }

  @override
  Future<void> updateProfileStats({
    required double heightCm,
    required double startingWeightKg,
  }) async {
    final profile = await getProfile();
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
  Future<void> updateCaloriePhase({
    required CaloriePhase phase,
    int? customCalories,
  }) async {
    final profile = await getProfile();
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
      if (totalMeals > 0 &&
          (completedMeals >= 4 || (completedMeals / totalMeals) >= 0.75)) {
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
    var cursor = todayConsistency.isComplete
        ? today.subtract(const Duration(days: 1))
        : today.subtract(const Duration(days: 1));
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
      caloriePhase: CaloriePhase.fromKey(row.caloriePhase),
      customCalorieTarget: row.customCalorieTarget,
      isDarkMode: row.isDarkMode,
      waterRemindersEnabled: row.waterRemindersEnabled,
      permissionBannerDismissed: row.permissionBannerDismissed,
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
