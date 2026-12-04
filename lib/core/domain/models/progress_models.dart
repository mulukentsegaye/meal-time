import 'package:meal_time/core/utils/time_utils.dart';

/// 30-day progressive calorie ramp phases.
enum CaloriePhase {
  week1(key: 'week1', label: 'Week 1', calories: 2300, subtitle: 'Appetite ramp'),
  week2(key: 'week2', label: 'Week 2', calories: 2650, subtitle: 'Steady build'),
  week3(key: 'week3', label: 'Week 3', calories: 2850, subtitle: 'Surplus stride'),
  week4(key: 'week4', label: 'Week 4', calories: 2900, subtitle: 'Full 6-meal target'),
  custom(key: 'custom', label: 'Custom', calories: 2900, subtitle: 'Personal target');

  const CaloriePhase({
    required this.key,
    required this.label,
    required this.calories,
    required this.subtitle,
  });

  final String key;
  final String label;
  final int calories;
  final String subtitle;

  static CaloriePhase fromKey(String key) {
    return CaloriePhase.values.firstWhere(
      (phase) => phase.key == key,
      orElse: () => CaloriePhase.week4,
    );
  }
}

/// User preferences, baseline anthropometrics, and phase settings.
class UserProfileModel {
  const UserProfileModel({
    required this.id,
    required this.heightCm,
    required this.startingWeightKg,
    required this.caloriePhase,
    required this.customCalorieTarget,
    required this.isDarkMode,
    required this.waterRemindersEnabled,
    required this.permissionBannerDismissed,
    required this.createdAt,
    required this.updatedAt,
    this.isDeleted = false,
    this.isSynced = false,
  });

  final String id;
  final double heightCm;
  final double startingWeightKg;
  final CaloriePhase caloriePhase;
  final int customCalorieTarget;
  final bool isDarkMode;
  final bool waterRemindersEnabled;
  final bool permissionBannerDismissed;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isDeleted;
  final bool isSynced;

  int get activeCalorieTarget => caloriePhase == CaloriePhase.custom
      ? customCalorieTarget
      : caloriePhase.calories;

  UserProfileModel copyWith({
    String? id,
    double? heightCm,
    double? startingWeightKg,
    CaloriePhase? caloriePhase,
    int? customCalorieTarget,
    bool? isDarkMode,
    bool? waterRemindersEnabled,
    bool? permissionBannerDismissed,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isDeleted,
    bool? isSynced,
  }) {
    return UserProfileModel(
      id: id ?? this.id,
      heightCm: heightCm ?? this.heightCm,
      startingWeightKg: startingWeightKg ?? this.startingWeightKg,
      caloriePhase: caloriePhase ?? this.caloriePhase,
      customCalorieTarget: customCalorieTarget ?? this.customCalorieTarget,
      isDarkMode: isDarkMode ?? this.isDarkMode,
      waterRemindersEnabled:
          waterRemindersEnabled ?? this.waterRemindersEnabled,
      permissionBannerDismissed:
          permissionBannerDismissed ?? this.permissionBannerDismissed,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isDeleted: isDeleted ?? this.isDeleted,
      isSynced: isSynced ?? this.isSynced,
    );
  }
}

/// Recorded body weight entry for the weekly weigh-in chart.
class WeightEntryModel {
  const WeightEntryModel({
    required this.id,
    required this.weightKg,
    required this.recordedAt,
    this.note,
    required this.createdAt,
    required this.updatedAt,
    this.isDeleted = false,
    this.isSynced = false,
  });

  final String id;
  final double weightKg;
  final DateTime recordedAt;
  final String? note;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isDeleted;
  final bool isSynced;

  double bmiForHeight(double heightCm) =>
      TimeUtils.calculateBmi(heightCm: heightCm, weightKg: weightKg);
}

enum ConsistencyLevel { empty, partial, complete }

/// One day's consistency summary for the 7-day strip and streak counter.
class DayConsistency {
  const DayConsistency({
    required this.dateKey,
    required this.date,
    required this.completedMeals,
    required this.totalMeals,
    required this.completedCalories,
    required this.waterMl,
    required this.level,
  });

  final String dateKey;
  final DateTime date;
  final int completedMeals;
  final int totalMeals;
  final int completedCalories;
  final int waterMl;
  final ConsistencyLevel level;

  bool get isComplete => level == ConsistencyLevel.complete;
}

class ConsistencySummary {
  const ConsistencySummary({
    required this.lastSevenDays,
    required this.currentStreak,
  });

  final List<DayConsistency> lastSevenDays;
  final int currentStreak;
}
