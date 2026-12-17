import 'package:drift/drift.dart';
import 'package:meal_time/core/database/app_database.dart';
import 'package:meal_time/core/domain/models/hydration_models.dart';
import 'package:meal_time/core/domain/repositories/hydration_repository.dart';
import 'package:meal_time/core/domain/services/routine_plan_builder.dart';
import 'package:uuid/uuid.dart';

class DriftHydrationRepository implements HydrationRepository {
  DriftHydrationRepository(this._db);

  final AppDatabase _db;
  static const _uuid = Uuid();

  @override
  Stream<List<HydrationWindowModel>> watchWindows() {
    final query = _db.select(_db.hydrationWindows)
      ..where((t) => t.isDeleted.equals(false))
      ..orderBy([(t) => OrderingTerm.asc(t.sortOrder)]);
    return query.watch().map((rows) => rows.map(_mapWindow).toList());
  }

  @override
  Future<List<HydrationWindowModel>> getWindows() async {
    final rows = await (_db.select(_db.hydrationWindows)
          ..where((t) => t.isDeleted.equals(false))
          ..orderBy([(t) => OrderingTerm.asc(t.sortOrder)]))
        .get();
    return rows.map(_mapWindow).toList();
  }

  @override
  Stream<List<HydrationLogModel>> watchDailyLogs(String dateKey) {
    final query = _db.select(_db.hydrationLogs)
      ..where((t) => t.dateKey.equals(dateKey) & t.isDeleted.equals(false))
      ..orderBy([(t) => OrderingTerm.desc(t.loggedAt)]);
    return query.watch().map((rows) => rows.map(_mapLog).toList());
  }

  @override
  Future<void> addIntake({
    required String dateKey,
    required int amountMl,
    String? windowId,
  }) async {
    final now = DateTime.now();
    await _db.into(_db.hydrationLogs).insert(
          HydrationLogsCompanion.insert(
            id: _uuid.v4(),
            createdAt: now,
            updatedAt: now,
            dateKey: dateKey,
            windowId: Value(windowId),
            amountMl: amountMl,
            loggedAt: now,
          ),
        );
  }

  @override
  Future<void> undoLastIntake(String dateKey) async {
    final latest = await (_db.select(_db.hydrationLogs)
          ..where((t) => t.dateKey.equals(dateKey) & t.isDeleted.equals(false))
          ..orderBy([
            (t) => OrderingTerm.desc(t.loggedAt),
            (t) => OrderingTerm.desc(t.createdAt),
          ])
          ..limit(1))
        .getSingleOrNull();
    if (latest == null) return;

    final now = DateTime.now();
    await (_db.update(_db.hydrationLogs)..where((t) => t.id.equals(latest.id)))
        .write(
      HydrationLogsCompanion(
        isDeleted: const Value(true),
        updatedAt: Value(now),
        isSynced: const Value(false),
      ),
    );
  }

  @override
  Future<void> softDeleteLog(String logId) async {
    final now = DateTime.now();
    await (_db.update(_db.hydrationLogs)..where((t) => t.id.equals(logId)))
        .write(
      HydrationLogsCompanion(
        isDeleted: const Value(true),
        updatedAt: Value(now),
        isSynced: const Value(false),
      ),
    );
  }

  @override
  Future<HydrationWindowModel?> toggleWindowReminder(
    String windowId,
    bool enabled,
  ) async {
    final now = DateTime.now();
    await (_db.update(_db.hydrationWindows)
          ..where((t) => t.id.equals(windowId)))
        .write(
      HydrationWindowsCompanion(
        reminderEnabled: Value(enabled),
        updatedAt: Value(now),
        isSynced: const Value(false),
      ),
    );
    final row = await (_db.select(_db.hydrationWindows)
          ..where((t) => t.id.equals(windowId)))
        .getSingleOrNull();
    return row == null ? null : _mapWindow(row);
  }

  @override
  Future<void> replaceWindows(List<PlannedHydrationWindowSpec> specs) async {
    final now = DateTime.now();
    await _db.transaction(() async {
      await (_db.update(_db.hydrationWindows)
            ..where((t) => t.isDeleted.equals(false)))
          .write(
        HydrationWindowsCompanion(
          isDeleted: const Value(true),
          updatedAt: Value(now),
          isSynced: const Value(false),
        ),
      );
      await _db.batch((batch) {
        for (var i = 0; i < specs.length; i++) {
          final w = specs[i];
          batch.insert(
            _db.hydrationWindows,
            HydrationWindowsCompanion.insert(
              id: _uuid.v4(),
              createdAt: now,
              updatedAt: now,
              label: w.label,
              startHour: w.startHour,
              startMinute: w.startMinute,
              endHour: w.endHour,
              endMinute: w.endMinute,
              targetMl: w.targetMl,
              reminderEnabled: const Value(true),
              notificationId: w.notificationId,
              sortOrder: Value(i),
            ),
          );
        }
      });
    });
  }

  HydrationWindowModel _mapWindow(HydrationWindowRow row) {
    return HydrationWindowModel(
      id: row.id,
      label: row.label,
      startHour: row.startHour,
      startMinute: row.startMinute,
      endHour: row.endHour,
      endMinute: row.endMinute,
      targetMl: row.targetMl,
      reminderEnabled: row.reminderEnabled,
      notificationId: row.notificationId,
      sortOrder: row.sortOrder,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
      isDeleted: row.isDeleted,
      isSynced: row.isSynced,
    );
  }

  HydrationLogModel _mapLog(HydrationLogRow row) {
    return HydrationLogModel(
      id: row.id,
      dateKey: row.dateKey,
      windowId: row.windowId,
      amountMl: row.amountMl,
      loggedAt: row.loggedAt,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
      isDeleted: row.isDeleted,
      isSynced: row.isSynced,
    );
  }
}
