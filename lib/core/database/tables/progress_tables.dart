import 'package:drift/drift.dart';
import 'package:meal_time/core/database/tables/sync_columns.dart';

@DataClassName('UserProfileRow')
class UserProfiles extends Table with SyncColumnsMixin {
  RealColumn get heightCm => real()();
  RealColumn get startingWeightKg => real()();
  TextColumn get goalType => text().withDefault(const Constant('gain'))();
  IntColumn get dailyWaterGoalMl =>
      integer().withDefault(const Constant(2500))();
  IntColumn get firstMealHour => integer().withDefault(const Constant(8))();
  IntColumn get firstMealMinute => integer().withDefault(const Constant(0))();
  IntColumn get mealsPerDay => integer().withDefault(const Constant(4))();
  TextColumn get caloriePhase => text().withDefault(const Constant('week4'))();
  IntColumn get customCalorieTarget => integer()();
  BoolColumn get workoutEnabled =>
      boolean().withDefault(const Constant(true))();
  TextColumn get workoutDays =>
      text().withDefault(const Constant('1,3,5'))();
  BoolColumn get mealRemindersEnabled =>
      boolean().withDefault(const Constant(true))();
  BoolColumn get isDarkMode => boolean().withDefault(const Constant(false))();
  BoolColumn get waterRemindersEnabled =>
      boolean().withDefault(const Constant(false))();
  BoolColumn get permissionBannerDismissed =>
      boolean().withDefault(const Constant(false))();
  BoolColumn get onboardingCompleted =>
      boolean().withDefault(const Constant(false))();
}

@DataClassName('WeightEntryRow')
class WeightEntries extends Table with SyncColumnsMixin {
  RealColumn get weightKg => real()();
  DateTimeColumn get recordedAt => dateTime()();
  TextColumn get note => text().nullable()();
}
