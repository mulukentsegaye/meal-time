import 'package:drift/drift.dart';
import 'package:meal_time/core/database/app_database.dart';
import 'package:meal_time/core/domain/models/workout_models.dart';
import 'package:meal_time/core/domain/repositories/workout_repository.dart';
import 'package:meal_time/core/domain/services/routine_plan_builder.dart';
import 'package:uuid/uuid.dart';

class DriftWorkoutRepository implements WorkoutRepository {
  DriftWorkoutRepository(this._db);

  final AppDatabase _db;
  static const _uuid = Uuid();

  @override
  Stream<List<WorkoutExerciseModel>> watchExercises() {
    final query = _db.select(_db.workoutExercises)
      ..where((t) => t.isDeleted.equals(false))
      ..orderBy([
        (t) => OrderingTerm.asc(t.sortOrder),
        (t) => OrderingTerm.asc(t.createdAt),
      ]);
    return query.watch().map((rows) => rows.map(_mapExercise).toList());
  }

  @override
  Stream<List<WorkoutSetLogModel>> watchSetLogsForDate(String dateKey) {
    final query = _db.select(_db.workoutSetLogs)
      ..where((t) => t.dateKey.equals(dateKey) & t.isDeleted.equals(false))
      ..orderBy([(t) => OrderingTerm.asc(t.setNumber)]);
    return query.watch().map((rows) => rows.map(_mapSetLog).toList());
  }

  @override
  Stream<List<WorkoutSetLogModel>> watchExerciseHistory(String exerciseId) {
    final query = _db.select(_db.workoutSetLogs)
      ..where((t) =>
          t.exerciseId.equals(exerciseId) &
          t.isCompleted.equals(true) &
          t.isDeleted.equals(false))
      ..orderBy([
        (t) => OrderingTerm.desc(t.dateKey),
        (t) => OrderingTerm.asc(t.setNumber),
      ]);
    return query.watch().map((rows) => rows.map(_mapSetLog).toList());
  }

  @override
  Stream<List<WorkoutSetLogModel>> watchCompletedSetLogs() {
    final query = _db.select(_db.workoutSetLogs)
      ..where((t) => t.isCompleted.equals(true) & t.isDeleted.equals(false))
      ..orderBy([
        (t) => OrderingTerm.desc(t.dateKey),
        (t) => OrderingTerm.asc(t.setNumber),
      ]);
    return query.watch().map((rows) => rows.map(_mapSetLog).toList());
  }

  @override
  Future<void> toggleSetLog({
    required String dateKey,
    required String exerciseId,
    required int setNumber,
    int? defaultReps,
  }) async {
    final now = DateTime.now();
    final existing = await (_db.select(_db.workoutSetLogs)
          ..where((t) =>
              t.dateKey.equals(dateKey) &
              t.exerciseId.equals(exerciseId) &
              t.setNumber.equals(setNumber) &
              t.isDeleted.equals(false)))
        .getSingleOrNull();

    if (existing == null) {
      await _db.into(_db.workoutSetLogs).insert(
            WorkoutSetLogsCompanion.insert(
              id: _uuid.v4(),
              createdAt: now,
              updatedAt: now,
              dateKey: dateKey,
              exerciseId: exerciseId,
              setNumber: setNumber,
              repsCompleted: Value(defaultReps),
              isCompleted: const Value(true),
              completedAt: Value(now),
            ),
          );
      return;
    }

    final nextCompleted = !existing.isCompleted;
    await (_db.update(_db.workoutSetLogs)
          ..where((t) => t.id.equals(existing.id)))
        .write(
      WorkoutSetLogsCompanion(
        isCompleted: Value(nextCompleted),
        repsCompleted: Value(
          nextCompleted
              ? (existing.repsCompleted ?? defaultReps)
              : existing.repsCompleted,
        ),
        completedAt: Value(nextCompleted ? now : null),
        updatedAt: Value(now),
        isSynced: const Value(false),
      ),
    );
  }

  @override
  Future<void> updateSetReps({
    required String dateKey,
    required String exerciseId,
    required int setNumber,
    required int repsCompleted,
  }) async {
    final now = DateTime.now();
    final existing = await (_db.select(_db.workoutSetLogs)
          ..where((t) =>
              t.dateKey.equals(dateKey) &
              t.exerciseId.equals(exerciseId) &
              t.setNumber.equals(setNumber) &
              t.isDeleted.equals(false)))
        .getSingleOrNull();

    if (existing == null) {
      await _db.into(_db.workoutSetLogs).insert(
            WorkoutSetLogsCompanion.insert(
              id: _uuid.v4(),
              createdAt: now,
              updatedAt: now,
              dateKey: dateKey,
              exerciseId: exerciseId,
              setNumber: setNumber,
              repsCompleted: Value(repsCompleted),
              isCompleted: const Value(true),
              completedAt: Value(now),
            ),
          );
      return;
    }

    await (_db.update(_db.workoutSetLogs)
          ..where((t) => t.id.equals(existing.id)))
        .write(
      WorkoutSetLogsCompanion(
        repsCompleted: Value(repsCompleted),
        isCompleted: const Value(true),
        completedAt: Value(existing.completedAt ?? now),
        updatedAt: Value(now),
        isSynced: const Value(false),
      ),
    );
  }

  @override
  Future<void> saveExercise({
    String? id,
    required String name,
    required int targetSets,
    required String targetReps,
    required String notes,
  }) async {
    final now = DateTime.now();
    if (id != null) {
      await (_db.update(_db.workoutExercises)..where((t) => t.id.equals(id)))
          .write(
        WorkoutExercisesCompanion(
          name: Value(name),
          targetSets: Value(targetSets),
          targetReps: Value(targetReps),
          notes: Value(notes),
          updatedAt: Value(now),
          isSynced: const Value(false),
        ),
      );
      return;
    }

    final maxOrderExpr = _db.workoutExercises.sortOrder.max();
    final maxOrder = await (_db.selectOnly(_db.workoutExercises)
          ..addColumns([maxOrderExpr]))
        .map((r) => r.read(maxOrderExpr) ?? -1)
        .getSingle();

    await _db.into(_db.workoutExercises).insert(
          WorkoutExercisesCompanion.insert(
            id: _uuid.v4(),
            createdAt: now,
            updatedAt: now,
            name: name,
            targetSets: targetSets,
            targetReps: targetReps,
            notes: Value(notes),
            sortOrder: Value(maxOrder + 1),
          ),
        );
  }

  @override
  Future<void> softDeleteExercise(String exerciseId) async {
    final now = DateTime.now();
    await (_db.update(_db.workoutExercises)
          ..where((t) => t.id.equals(exerciseId)))
        .write(
      WorkoutExercisesCompanion(
        isDeleted: const Value(true),
        updatedAt: Value(now),
        isSynced: const Value(false),
      ),
    );
  }

  @override
  Future<void> seedBeginnerWorkoutIfEmpty() async {
    final existing = await (_db.select(_db.workoutExercises)
          ..where((t) => t.isDeleted.equals(false))
          ..limit(1))
        .get();
    if (existing.isNotEmpty) return;

    final now = DateTime.now();
    final exercises = RoutinePlanBuilder.beginnerWorkoutExercises();
    await _db.batch((batch) {
      for (var i = 0; i < exercises.length; i++) {
        final e = exercises[i];
        batch.insert(
          _db.workoutExercises,
          WorkoutExercisesCompanion.insert(
            id: _uuid.v4(),
            createdAt: now,
            updatedAt: now,
            name: e.name,
            targetSets: e.targetSets,
            targetReps: e.targetReps,
            notes: Value(e.notes),
            sortOrder: Value(i),
          ),
        );
      }
    });
  }

  WorkoutExerciseModel _mapExercise(WorkoutExerciseRow row) {
    return WorkoutExerciseModel(
      id: row.id,
      name: row.name,
      targetSets: row.targetSets,
      targetReps: row.targetReps,
      notes: row.notes,
      sortOrder: row.sortOrder,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
      isDeleted: row.isDeleted,
      isSynced: row.isSynced,
    );
  }

  WorkoutSetLogModel _mapSetLog(WorkoutSetLogRow row) {
    return WorkoutSetLogModel(
      id: row.id,
      dateKey: row.dateKey,
      exerciseId: row.exerciseId,
      setNumber: row.setNumber,
      repsCompleted: row.repsCompleted,
      isCompleted: row.isCompleted,
      completedAt: row.completedAt,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
      isDeleted: row.isDeleted,
      isSynced: row.isSynced,
    );
  }
}
