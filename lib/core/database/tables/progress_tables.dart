import 'package:drift/drift.dart';
import 'package:meal_time/core/database/tables/sync_columns.dart';

@DataClassName('UserProfileRow')
class UserProfiles extends Table with SyncColumnsMixin {
  RealColumn get heightCm => real().withDefault(const Constant(185.0))();
  RealColumn get startingWeightKg => real().withDefault(const Constant(53.0))();
  TextColumn get caloriePhase => text().withDefault(const Constant('week4'))();
  IntColumn get customCalorieTarget =>
      integer().withDefault(const Constant(2900))();
  BoolColumn get isDarkMode => boolean().withDefault(const Constant(false))();
  BoolColumn get waterRemindersEnabled =>
      boolean().withDefault(const Constant(false))();
  BoolColumn get permissionBannerDismissed =>
      boolean().withDefault(const Constant(false))();
}

@DataClassName('WeightEntryRow')
class WeightEntries extends Table with SyncColumnsMixin {
  RealColumn get weightKg => real()();
  DateTimeColumn get recordedAt => dateTime()();
  TextColumn get note => text().nullable()();
}
