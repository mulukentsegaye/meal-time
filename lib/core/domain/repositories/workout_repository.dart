import 'package:meal_time/core/domain/models/workout_models.dart';

/// Abstract contract for the Mon/Wed/Fri workout routine and set logs.
abstract class WorkoutRepository {
  Stream<List<WorkoutExerciseModel>> watchExercises();

  Stream<List<WorkoutSetLogModel>> watchSetLogsForDate(String dateKey);

  Future<void> toggleSetLog({
    required String dateKey,
    required String exerciseId,
    required int setNumber,
    int? defaultReps,
  });

  Future<void> updateSetReps({
    required String dateKey,
    required String exerciseId,
    required int setNumber,
    required int repsCompleted,
  });

  Future<void> saveExercise({
    String? id,
    required String name,
    required int targetSets,
    required String targetReps,
    required String notes,
  });

  Future<void> softDeleteExercise(String exerciseId);

  Future<void> seedBeginnerWorkoutIfEmpty();
}
