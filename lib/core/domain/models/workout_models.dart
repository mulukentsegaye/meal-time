/// Editable exercise template in the Mon / Wed / Fri beginner routine.
class WorkoutExerciseModel {
  const WorkoutExerciseModel({
    required this.id,
    required this.name,
    required this.targetSets,
    required this.targetReps,
    required this.notes,
    required this.sortOrder,
    required this.createdAt,
    required this.updatedAt,
    this.isDeleted = false,
    this.isSynced = false,
  });

  final String id;
  final String name;
  final int targetSets;
  final String targetReps;
  final String notes;
  final int sortOrder;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isDeleted;
  final bool isSynced;

  /// Parses a sensible default integer rep count from [targetReps] (e.g. `6–8 reps` -> `8`).
  int get suggestedRepsCount {
    final matches = RegExp(r'\d+').allMatches(targetReps).toList();
    if (matches.isEmpty) return 8;
    return int.tryParse(matches.last.group(0)!) ?? 8;
  }

  WorkoutExerciseModel copyWith({
    String? id,
    String? name,
    int? targetSets,
    String? targetReps,
    String? notes,
    int? sortOrder,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isDeleted,
    bool? isSynced,
  }) {
    return WorkoutExerciseModel(
      id: id ?? this.id,
      name: name ?? this.name,
      targetSets: targetSets ?? this.targetSets,
      targetReps: targetReps ?? this.targetReps,
      notes: notes ?? this.notes,
      sortOrder: sortOrder ?? this.sortOrder,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isDeleted: isDeleted ?? this.isDeleted,
      isSynced: isSynced ?? this.isSynced,
    );
  }
}

/// Logged set completion & rep count for a given day and exercise.
class WorkoutSetLogModel {
  const WorkoutSetLogModel({
    required this.id,
    required this.dateKey,
    required this.exerciseId,
    required this.setNumber,
    this.repsCompleted,
    required this.isCompleted,
    this.completedAt,
    required this.createdAt,
    required this.updatedAt,
    this.isDeleted = false,
    this.isSynced = false,
  });

  final String id;
  final String dateKey;
  final String exerciseId;
  final int setNumber;
  final int? repsCompleted;
  final bool isCompleted;
  final DateTime? completedAt;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isDeleted;
  final bool isSynced;
}
