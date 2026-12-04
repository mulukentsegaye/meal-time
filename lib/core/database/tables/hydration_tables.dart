import 'package:drift/drift.dart';
import 'package:meal_time/core/database/tables/sync_columns.dart';

@DataClassName('HydrationWindowRow')
class HydrationWindows extends Table with SyncColumnsMixin {
  TextColumn get label => text()();
  IntColumn get startHour => integer()();
  IntColumn get startMinute => integer()();
  IntColumn get endHour => integer()();
  IntColumn get endMinute => integer()();
  IntColumn get targetMl => integer()();
  BoolColumn get reminderEnabled => boolean().withDefault(const Constant(true))();
  IntColumn get notificationId => integer()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
}

@DataClassName('HydrationLogRow')
@TableIndex(name: 'idx_hydration_logs_date_key', columns: {#dateKey})
class HydrationLogs extends Table with SyncColumnsMixin {
  TextColumn get dateKey => text()();
  TextColumn get windowId => text().nullable()();
  IntColumn get amountMl => integer()();
  DateTimeColumn get loggedAt => dateTime()();
}
