import 'package:drift/drift.dart';
import 'package:meal_time/core/database/tables/sync_columns.dart';

@DataClassName('MealTemplateRow')
class MealTemplates extends Table with SyncColumnsMixin {
  TextColumn get title => text()();
  TextColumn get description => text()();
  IntColumn get calories => integer()();
  IntColumn get hour => integer()();
  IntColumn get minute => integer()();
  BoolColumn get reminderEnabled => boolean().withDefault(const Constant(true))();
  IntColumn get notificationId => integer()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
}

@DataClassName('DailyMealLogRow')
@TableIndex(name: 'idx_daily_meal_logs_date_key', columns: {#dateKey})
class DailyMealLogs extends Table with SyncColumnsMixin {
  TextColumn get dateKey => text()();
  TextColumn get templateId => text().nullable()();
  TextColumn get title => text()();
  TextColumn get description => text()();
  IntColumn get calories => integer()();
  IntColumn get hour => integer()();
  IntColumn get minute => integer()();
  BoolColumn get reminderEnabled => boolean().withDefault(const Constant(true))();
  IntColumn get notificationId => integer()();
  BoolColumn get isCompleted => boolean().withDefault(const Constant(false))();
  DateTimeColumn get completedAt => dateTime().nullable()();
  BoolColumn get isCustomForDay => boolean().withDefault(const Constant(false))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
}
