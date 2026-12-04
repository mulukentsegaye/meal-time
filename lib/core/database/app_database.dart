import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:path_provider/path_provider.dart';
import 'package:meal_time/core/database/seed_data.dart';
import 'package:meal_time/core/database/tables/hydration_tables.dart';
import 'package:meal_time/core/database/tables/meal_tables.dart';
import 'package:meal_time/core/database/tables/progress_tables.dart';
import 'package:meal_time/core/database/tables/workout_tables.dart';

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
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (Migrator m) async {
          await m.createAll();
          await SeedData.seedInitialDataIfEmpty(this);
        },
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON');
          await SeedData.seedInitialDataIfEmpty(this);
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
