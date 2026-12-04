import 'package:meal_time/core/utils/time_utils.dart';

/// User's primary nutrition & routine focus chosen during onboarding.
enum UserGoal {
  weightGain(
    key: 'gain',
    title: 'Steady Weight Gain',
    subtitle: 'Calorie surplus with structured, appetite-friendly meals',
    calorieOffset: 450,
  ),
  muscleBuild(
    key: 'strength',
    title: 'Build Muscle & Strength',
    subtitle: 'Moderate surplus paired with 3x/week home training',
    calorieOffset: 300,
  ),
  consistency(
    key: 'consistency',
    title: 'Consistent Daily Routine',
    subtitle: 'Reliable meal timing & smart hydration habits',
    calorieOffset: 0,
  ),
  custom(
    key: 'custom',
    title: 'Custom Focus',
    subtitle: 'Set your own calorie pace, meal count & schedule',
    calorieOffset: 0,
  );

  const UserGoal({
    required this.key,
    required this.title,
    required this.subtitle,
    required this.calorieOffset,
  });

  final String key;
  final String title;
  final String subtitle;
  final int calorieOffset;

  static UserGoal fromKey(String key) {
    return UserGoal.values.firstWhere(
      (g) => g.key == key,
      orElse: () => UserGoal.weightGain,
    );
  }
}

/// 30-day progressive calorie ramp phases anchored to the user's chosen target.
enum CaloriePhase {
  week1(key: 'week1', label: 'Week 1', multiplier: 0.80, subtitle: 'Appetite ramp'),
  week2(key: 'week2', label: 'Week 2', multiplier: 0.90, subtitle: 'Steady build'),
  week3(key: 'week3', label: 'Week 3', multiplier: 0.96, subtitle: 'Surplus stride'),
  week4(key: 'week4', label: 'Week 4', multiplier: 1.00, subtitle: 'Full daily target'),
  custom(key: 'custom', label: 'Custom', multiplier: 1.00, subtitle: 'Personal target');

  const CaloriePhase({
    required this.key,
    required this.label,
    required this.multiplier,
    required this.subtitle,
  });

  final String key;
  final String label;
  final double multiplier;
  final String subtitle;

  /// Computes phase target relative to the user's base daily target.
  int targetForBase(int baseDailyTarget) {
    if (this == CaloriePhase.week4 || this == CaloriePhase.custom) {
      return baseDailyTarget;
    }
    final raw = baseDailyTarget * multiplier;
    return (raw / 50).round() * 50;
  }

  static CaloriePhase fromKey(String key) {
    return CaloriePhase.values.firstWhere(
      (phase) => phase.key == key,
      orElse: () => CaloriePhase.week4,
    );
  }
}

/// User preferences, baseline anthropometrics, and onboarding choices.
class UserProfileModel {
  const UserProfileModel({
    required this.id,
    required this.heightCm,
    required this.startingWeightKg,
    required this.goalType,
    required this.dailyWaterGoalMl,
    required this.firstMealHour,
    required this.firstMealMinute,
    required this.mealsPerDay,
    required this.caloriePhase,
    required this.customCalorieTarget,
    required this.workoutEnabled,
    required this.workoutDays,
    required this.mealRemindersEnabled,
    required this.isDarkMode,
    required this.waterRemindersEnabled,
    required this.permissionBannerDismissed,
    required this.onboardingCompleted,
    required this.createdAt,
    required this.updatedAt,
    this.isDeleted = false,
    this.isSynced = false,
  });

  final String id;
  final double heightCm;
  final double startingWeightKg;
  final UserGoal goalType;
  final int dailyWaterGoalMl;
  final int firstMealHour;
  final int firstMealMinute;
  final int mealsPerDay;
  final CaloriePhase caloriePhase;
  final int customCalorieTarget;
  final bool workoutEnabled;
  final List<int> workoutDays;
  final bool mealRemindersEnabled;
  final bool isDarkMode;
  final bool waterRemindersEnabled;
  final bool permissionBannerDismissed;
  final bool onboardingCompleted;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isDeleted;
  final bool isSynced;

  int get activeCalorieTarget => caloriePhase.targetForBase(customCalorieTarget);

  UserProfileModel copyWith({
    String? id,
    double? heightCm,
    double? startingWeightKg,
    UserGoal? goalType,
    int? dailyWaterGoalMl,
    int? firstMealHour,
    int? firstMealMinute,
    int? mealsPerDay,
    CaloriePhase? caloriePhase,
    int? customCalorieTarget,
    bool? workoutEnabled,
    List<int>? workoutDays,
    bool? mealRemindersEnabled,
    bool? isDarkMode,
    bool? waterRemindersEnabled,
    bool? permissionBannerDismissed,
    bool? onboardingCompleted,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isDeleted,
    bool? isSynced,
  }) {
    return UserProfileModel(
      id: id ?? this.id,
      heightCm: heightCm ?? this.heightCm,
      startingWeightKg: startingWeightKg ?? this.startingWeightKg,
      goalType: goalType ?? this.goalType,
      dailyWaterGoalMl: dailyWaterGoalMl ?? this.dailyWaterGoalMl,
      firstMealHour: firstMealHour ?? this.firstMealHour,
      firstMealMinute: firstMealMinute ?? this.firstMealMinute,
      mealsPerDay: mealsPerDay ?? this.mealsPerDay,
      caloriePhase: caloriePhase ?? this.caloriePhase,
      customCalorieTarget: customCalorieTarget ?? this.customCalorieTarget,
      workoutEnabled: workoutEnabled ?? this.workoutEnabled,
      workoutDays: workoutDays ?? this.workoutDays,
      mealRemindersEnabled: mealRemindersEnabled ?? this.mealRemindersEnabled,
      isDarkMode: isDarkMode ?? this.isDarkMode,
      waterRemindersEnabled:
          waterRemindersEnabled ?? this.waterRemindersEnabled,
      permissionBannerDismissed:
          permissionBannerDismissed ?? this.permissionBannerDismissed,
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isDeleted: isDeleted ?? this.isDeleted,
      isSynced: isSynced ?? this.isSynced,
    );
  }
}

/// Payload collected during onboarding to initialize a personalized plan.
class OnboardingInput {
  const OnboardingInput({
    required this.heightCm,
    required this.weightKg,
    required this.goal,
    required this.dailyCalorieTarget,
    required this.dailyWaterGoalMl,
    required this.mealsPerDay,
    required this.firstMealHour,
    required this.firstMealMinute,
    required this.workoutEnabled,
    this.workoutDays = const [1, 3, 5],
    required this.mealRemindersEnabled,
    required this.waterRemindersEnabled,
  });

  final double heightCm;
  final double weightKg;
  final UserGoal goal;
  final int dailyCalorieTarget;
  final int dailyWaterGoalMl;
  final int mealsPerDay;
  final int firstMealHour;
  final int firstMealMinute;
  final bool workoutEnabled;
  final List<int> workoutDays;
  final bool mealRemindersEnabled;
  final bool waterRemindersEnabled;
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
