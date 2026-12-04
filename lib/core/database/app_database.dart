import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:meal_time/core/database/tables/hydration_tables.dart';
import 'package:meal_time/core/database/tables/meal_tables.dart';
import 'package:meal_time/core/database/tables/progress_tables.dart';
import 'package:meal_time/core/database/tables/workout_tables.dart';
import 'package:path_provider/path_provider.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    MealTemplates,
    DailyMealLogs,
    HydrationWindows,
    HydrationLogs,
    WorkoutExercises,
    WorkoutSetLogs,
    UserProfiles,
    WeightEntries,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  AppDatabase.forTesting(super.e);

  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (Migrator m) async {
          await m.createAll();
        },
        onUpgrade: (Migrator m, int from, int to) async {
          if (from < 2) {
            await m.addColumn(userProfiles, userProfiles.goalType);
            await m.addColumn(userProfiles, userProfiles.dailyWaterGoalMl);
            await m.addColumn(userProfiles, userProfiles.firstMealHour);
            await m.addColumn(userProfiles, userProfiles.firstMealMinute);
            await m.addColumn(userProfiles, userProfiles.mealsPerDay);
            await m.addColumn(userProfiles, userProfiles.workoutEnabled);
            await m.addColumn(userProfiles, userProfiles.mealRemindersEnabled);
            await m.addColumn(userProfiles, userProfiles.onboardingCompleted);
          }
          if (from < 3) {
            await m.addColumn(userProfiles, userProfiles.workoutDays);
          }
        },
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON');
        },
      );

  static QueryExecutor _openConnection() {
    return driftDatabase(
      name: 'meal_time_db',
      native: DriftNativeOptions(
        databaseDirectory: getApplicationDocumentsDirectory,
        shareAcrossIsolates: false,
      ),
    );
  }
}
