import 'package:drift/drift.dart';

/// Sync-ready metadata columns required on every Drift table so cloud sync
/// (e.g., Supabase / REST) can be added without modifying UI or domain logic.
mixin SyncColumnsMixin on Table {
  TextColumn get id => text()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  BoolColumn get isDeleted => boolean().withDefault(const Constant(false))();
  BoolColumn get isSynced => boolean().withDefault(const Constant(false))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}
