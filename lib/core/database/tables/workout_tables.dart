import 'package:drift/drift.dart';
import 'package:meal_time/core/database/tables/sync_columns.dart';

@DataClassName('WorkoutExerciseRow')
class WorkoutExercises extends Table with SyncColumnsMixin {
  TextColumn get name => text()();
  IntColumn get targetSets => integer()();
  TextColumn get targetReps => text()();
  TextColumn get notes => text().withDefault(const Constant(''))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
}

@DataClassName('WorkoutSetLogRow')
@TableIndex(name: 'idx_workout_set_logs_date_key', columns: {#dateKey})
class WorkoutSetLogs extends Table with SyncColumnsMixin {
  TextColumn get dateKey => text()();
  TextColumn get exerciseId => text()();
  IntColumn get setNumber => integer()();
  IntColumn get repsCompleted => integer().nullable()();
  BoolColumn get isCompleted => boolean().withDefault(const Constant(false))();
  DateTimeColumn get completedAt => dateTime().nullable()();
}
