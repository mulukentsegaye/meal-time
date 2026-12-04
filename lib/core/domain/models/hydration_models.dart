/// Domain entity for one of the scheduled daily hydration windows.
class HydrationWindowModel {
  const HydrationWindowModel({
    required this.id,
    required this.label,
    required this.startHour,
    required this.startMinute,
    required this.endHour,
    required this.endMinute,
    required this.targetMl,
    required this.reminderEnabled,
    required this.notificationId,
    required this.sortOrder,
    required this.createdAt,
    required this.updatedAt,
    this.isDeleted = false,
    this.isSynced = false,
  });

  final String id;
  final String label;
  final int startHour;
  final int startMinute;
  final int endHour;
  final int endMinute;
  final int targetMl;
  final bool reminderEnabled;
  final int notificationId;
  final int sortOrder;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isDeleted;
  final bool isSynced;

  HydrationWindowModel copyWith({
    String? id,
    String? label,
    int? startHour,
    int? startMinute,
    int? endHour,
    int? endMinute,
    int? targetMl,
    bool? reminderEnabled,
    int? notificationId,
    int? sortOrder,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isDeleted,
    bool? isSynced,
  }) {
    return HydrationWindowModel(
      id: id ?? this.id,
      label: label ?? this.label,
      startHour: startHour ?? this.startHour,
      startMinute: startMinute ?? this.startMinute,
      endHour: endHour ?? this.endHour,
      endMinute: endMinute ?? this.endMinute,
      targetMl: targetMl ?? this.targetMl,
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

/// Individual water intake entry recorded for a day.
class HydrationLogModel {
  const HydrationLogModel({
    required this.id,
    required this.dateKey,
    this.windowId,
    required this.amountMl,
    required this.loggedAt,
    required this.createdAt,
    required this.updatedAt,
    this.isDeleted = false,
    this.isSynced = false,
  });

  final String id;
  final String dateKey;
  final String? windowId;
  final int amountMl;
  final DateTime loggedAt;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isDeleted;
  final bool isSynced;
}

/// Live pre-meal water buffer evaluation derived from the next uncompleted meal.
class WaterBufferStatus {
  const WaterBufferStatus({
    required this.isHoldWindow,
    this.minutesUntilMeal,
    this.nextMealTitle,
  });

  final bool isHoldWindow;
  final int? minutesUntilMeal;
  final String? nextMealTitle;

  String get pillText {
    if (isHoldWindow && minutesUntilMeal != null) {
      return 'Hold water — meal in $minutesUntilMeal min';
    }
    return 'Safe window to hydrate';
  }
}
