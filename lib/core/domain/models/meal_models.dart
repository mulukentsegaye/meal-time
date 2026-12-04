/// Domain entity representing an editable recurring daily meal template.
class MealTemplateModel {
  const MealTemplateModel({
    required this.id,
    required this.title,
    required this.description,
    required this.calories,
    required this.hour,
    required this.minute,
    required this.reminderEnabled,
    required this.notificationId,
    required this.sortOrder,
    required this.createdAt,
    required this.updatedAt,
    this.isDeleted = false,
    this.isSynced = false,
  });

  final String id;
  final String title;
  final String description;
  final int calories;
  final int hour;
  final int minute;
  final bool reminderEnabled;
  final int notificationId;
  final int sortOrder;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isDeleted;
  final bool isSynced;

  int get minutesFromMidnight => hour * 60 + minute;

  MealTemplateModel copyWith({
    String? id,
    String? title,
    String? description,
    int? calories,
    int? hour,
    int? minute,
    bool? reminderEnabled,
    int? notificationId,
    int? sortOrder,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isDeleted,
    bool? isSynced,
  }) {
    return MealTemplateModel(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      calories: calories ?? this.calories,
      hour: hour ?? this.hour,
      minute: minute ?? this.minute,
      reminderEnabled: reminderEnabled ?? this.reminderEnabled,
      notificationId: notificationId ?? this.notificationId,
      sortOrder: sortOrder ?? this.sortOrder,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isDeleted: isDeleted ?? this.isDeleted,
      isSynced: isSynced ?? this.isSynced,
    );
  }
}

/// Domain entity representing a concrete meal log entry on a specific day.
class DailyMealLogModel {
  const DailyMealLogModel({
    required this.id,
    required this.dateKey,
    this.templateId,
    required this.title,
    required this.description,
    required this.calories,
    required this.hour,
    required this.minute,
    required this.reminderEnabled,
    required this.notificationId,
    required this.isCompleted,
    this.completedAt,
    this.isCustomForDay = false,
    required this.sortOrder,
    required this.createdAt,
    required this.updatedAt,
    this.isDeleted = false,
    this.isSynced = false,
  });

  final String id;
  final String dateKey;
  final String? templateId;
  final String title;
  final String description;
  final int calories;
  final int hour;
  final int minute;
  final bool reminderEnabled;
  final int notificationId;
  final bool isCompleted;
  final DateTime? completedAt;
  final bool isCustomForDay;
  final int sortOrder;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isDeleted;
  final bool isSynced;

  int get minutesFromMidnight => hour * 60 + minute;

  DailyMealLogModel copyWith({
    String? id,
    String? dateKey,
    String? templateId,
    String? title,
    String? description,
    int? calories,
    int? hour,
    int? minute,
    bool? reminderEnabled,
    int? notificationId,
    bool? isCompleted,
    DateTime? completedAt,
    bool clearCompletedAt = false,
    bool? isCustomForDay,
    int? sortOrder,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isDeleted,
    bool? isSynced,
  }) {
    return DailyMealLogModel(
      id: id ?? this.id,
      dateKey: dateKey ?? this.dateKey,
      templateId: templateId ?? this.templateId,
      title: title ?? this.title,
      description: description ?? this.description,
      calories: calories ?? this.calories,
      hour: hour ?? this.hour,
      minute: minute ?? this.minute,
      reminderEnabled: reminderEnabled ?? this.reminderEnabled,
      notificationId: notificationId ?? this.notificationId,
      isCompleted: isCompleted ?? this.isCompleted,
      completedAt: clearCompletedAt ? null : (completedAt ?? this.completedAt),
      isCustomForDay: isCustomForDay ?? this.isCustomForDay,
      sortOrder: sortOrder ?? this.sortOrder,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isDeleted: isDeleted ?? this.isDeleted,
      isSynced: isSynced ?? this.isSynced,
    );
  }
}
