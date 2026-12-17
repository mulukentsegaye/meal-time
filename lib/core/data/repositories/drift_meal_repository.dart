import 'package:drift/drift.dart';
import 'package:meal_time/core/database/app_database.dart';
import 'package:meal_time/core/domain/models/meal_models.dart';
import 'package:meal_time/core/domain/repositories/meal_repository.dart';
import 'package:meal_time/core/domain/services/routine_plan_builder.dart';
import 'package:uuid/uuid.dart';

class DriftMealRepository implements MealRepository {
  DriftMealRepository(this._db);

  final AppDatabase _db;
  static const _uuid = Uuid();

  @override
  Stream<List<MealTemplateModel>> watchTemplates() {
    final query = _db.select(_db.mealTemplates)
      ..where((t) => t.isDeleted.equals(false))
      ..orderBy([
        (t) => OrderingTerm.asc(t.hour),
        (t) => OrderingTerm.asc(t.minute),
        (t) => OrderingTerm.asc(t.sortOrder),
      ]);
    return query.watch().map((rows) => rows.map(_mapTemplate).toList());
  }

  @override
  Future<List<MealTemplateModel>> getTemplates() async {
    final rows = await (_db.select(_db.mealTemplates)
          ..where((t) => t.isDeleted.equals(false))
          ..orderBy([
            (t) => OrderingTerm.asc(t.hour),
            (t) => OrderingTerm.asc(t.minute),
            (t) => OrderingTerm.asc(t.sortOrder),
          ]))
        .get();
    return rows.map(_mapTemplate).toList();
  }

  @override
  Stream<List<DailyMealLogModel>> watchDailyLogs(String dateKey) {
    final query = _db.select(_db.dailyMealLogs)
      ..where((t) => t.dateKey.equals(dateKey) & t.isDeleted.equals(false))
      ..orderBy([
        (t) => OrderingTerm.asc(t.hour),
        (t) => OrderingTerm.asc(t.minute),
        (t) => OrderingTerm.asc(t.sortOrder),
      ]);
    return query.watch().map((rows) => rows.map(_mapLog).toList());
  }

  @override
  Stream<List<DailyMealLogModel>> watchTemplateLogs(String templateId) {
    final query = _db.select(_db.dailyMealLogs)
      ..where(
          (t) => t.templateId.equals(templateId) & t.isDeleted.equals(false))
      ..orderBy([(t) => OrderingTerm.desc(t.dateKey)]);
    return query.watch().map((rows) => rows.map(_mapLog).toList());
  }

  @override
  Future<List<DailyMealLogModel>> getDailyLogs(String dateKey) async {
    final rows = await (_db.select(_db.dailyMealLogs)
          ..where((t) => t.dateKey.equals(dateKey) & t.isDeleted.equals(false))
          ..orderBy([
            (t) => OrderingTerm.asc(t.hour),
            (t) => OrderingTerm.asc(t.minute),
            (t) => OrderingTerm.asc(t.sortOrder),
          ]))
        .get();
    return rows.map(_mapLog).toList();
  }

  @override
  Future<void> ensureDailyLogsForDate(String dateKey) async {
    await _db.transaction(() async {
      final existingCountExpr = _db.dailyMealLogs.id.count();
      final countQuery = _db.selectOnly(_db.dailyMealLogs)
        ..addColumns([existingCountExpr])
        ..where(_db.dailyMealLogs.dateKey.equals(dateKey));
      final existingCount = await countQuery
          .map((row) => row.read(existingCountExpr) ?? 0)
          .getSingle();

      if (existingCount > 0) return;

      final templates = await (_db.select(_db.mealTemplates)
            ..where((t) => t.isDeleted.equals(false))
            ..orderBy([
              (t) => OrderingTerm.asc(t.hour),
              (t) => OrderingTerm.asc(t.minute),
              (t) => OrderingTerm.asc(t.sortOrder),
            ]))
          .get();

      if (templates.isEmpty) return;

      final now = DateTime.now();
      await _db.batch((batch) {
        for (final tpl in templates) {
          batch.insert(
            _db.dailyMealLogs,
            DailyMealLogsCompanion.insert(
              id: _uuid.v4(),
              createdAt: now,
              updatedAt: now,
              dateKey: dateKey,
              templateId: Value(tpl.id),
              title: tpl.title,
              description: tpl.description,
              calories: tpl.calories,
              hour: tpl.hour,
              minute: tpl.minute,
              reminderEnabled: Value(tpl.reminderEnabled),
              notificationId: tpl.notificationId,
              isCompleted: const Value(false),
              isCustomForDay: const Value(false),
              sortOrder: Value(tpl.sortOrder),
            ),
          );
        }
      });
    });
  }

  @override
  Future<void> toggleMealCompleted(String logId, bool isCompleted) async {
    final now = DateTime.now();
    await (_db.update(_db.dailyMealLogs)..where((t) => t.id.equals(logId)))
        .write(
      DailyMealLogsCompanion(
        isCompleted: Value(isCompleted),
        completedAt: Value(isCompleted ? now : null),
        updatedAt: Value(now),
        isSynced: const Value(false),
      ),
    );
  }

  @override
  Future<DailyMealLogModel> saveMealForTodayOnly({
    String? logId,
    required String dateKey,
    required String title,
    required String description,
    required int calories,
    required int hour,
    required int minute,
    required bool reminderEnabled,
  }) async {
    final now = DateTime.now();
    if (logId != null) {
      await (_db.update(_db.dailyMealLogs)..where((t) => t.id.equals(logId)))
          .write(
        DailyMealLogsCompanion(
          title: Value(title),
          description: Value(description),
          calories: Value(calories),
          hour: Value(hour),
          minute: Value(minute),
          reminderEnabled: Value(reminderEnabled),
          isCustomForDay: const Value(true),
          updatedAt: Value(now),
          isSynced: const Value(false),
        ),
      );
      final updated = await (_db.select(_db.dailyMealLogs)
            ..where((t) => t.id.equals(logId)))
          .getSingle();
      return _mapLog(updated);
    }

    final notifId = await _nextNotificationId();
    final id = _uuid.v4();
    await _db.into(_db.dailyMealLogs).insert(
          DailyMealLogsCompanion.insert(
            id: id,
            createdAt: now,
            updatedAt: now,
            dateKey: dateKey,
            templateId: const Value(null),
            title: title,
            description: description,
            calories: calories,
            hour: hour,
            minute: minute,
            reminderEnabled: Value(reminderEnabled),
            notificationId: notifId,
            isCompleted: const Value(false),
            isCustomForDay: const Value(true),
            sortOrder: Value(hour * 60 + minute),
          ),
        );
    final inserted = await (_db.select(_db.dailyMealLogs)
          ..where((t) => t.id.equals(id)))
        .getSingle();
    return _mapLog(inserted);
  }

  @override
  Future<MealTemplateModel> saveMealAsDefaultEveryDay({
    String? templateId,
    String? sourceLogId,
    required String dateKey,
    required String title,
    required String description,
    required int calories,
    required int hour,
    required int minute,
    required bool reminderEnabled,
  }) async {
    final now = DateTime.now();
    return _db.transaction(() async {
      late MealTemplateRow savedTemplate;

      if (templateId != null) {
        await (_db.update(_db.mealTemplates)
              ..where((t) => t.id.equals(templateId)))
            .write(
          MealTemplatesCompanion(
            title: Value(title),
            description: Value(description),
            calories: Value(calories),
            hour: Value(hour),
            minute: Value(minute),
            reminderEnabled: Value(reminderEnabled),
            updatedAt: Value(now),
            isSynced: const Value(false),
          ),
        );
        savedTemplate = await (_db.select(_db.mealTemplates)
              ..where((t) => t.id.equals(templateId)))
            .getSingle();

        await (_db.update(_db.dailyMealLogs)
              ..where((t) =>
                  t.dateKey.equals(dateKey) &
                  t.isDeleted.equals(false) &
                  (t.templateId.equals(templateId) |
                      (sourceLogId != null
                          ? t.id.equals(sourceLogId)
                          : const Constant(false)))))
            .write(
          DailyMealLogsCompanion(
            templateId: Value(savedTemplate.id),
            title: Value(title),
            description: Value(description),
            calories: Value(calories),
            hour: Value(hour),
            minute: Value(minute),
            reminderEnabled: Value(reminderEnabled),
            notificationId: Value(savedTemplate.notificationId),
            isCustomForDay: const Value(false),
            updatedAt: Value(now),
            isSynced: const Value(false),
          ),
        );
      } else {
        final notifId = await _nextNotificationId();
        final newTemplateId = _uuid.v4();
        await _db.into(_db.mealTemplates).insert(
              MealTemplatesCompanion.insert(
                id: newTemplateId,
                createdAt: now,
                updatedAt: now,
                title: title,
                description: description,
                calories: calories,
                hour: hour,
                minute: minute,
                reminderEnabled: Value(reminderEnabled),
                notificationId: notifId,
                sortOrder: Value(hour * 60 + minute),
              ),
            );
        savedTemplate = await (_db.select(_db.mealTemplates)
              ..where((t) => t.id.equals(newTemplateId)))
            .getSingle();

        if (sourceLogId != null) {
          await (_db.update(_db.dailyMealLogs)
                ..where((t) => t.id.equals(sourceLogId)))
              .write(
            DailyMealLogsCompanion(
              templateId: Value(savedTemplate.id),
              title: Value(title),
              description: Value(description),
              calories: Value(calories),
              hour: Value(hour),
              minute: Value(minute),
              reminderEnabled: Value(reminderEnabled),
              notificationId: Value(savedTemplate.notificationId),
              isCustomForDay: const Value(false),
              updatedAt: Value(now),
              isSynced: const Value(false),
            ),
          );
        } else {
          final anyToday = await (_db.select(_db.dailyMealLogs)
                ..where((t) => t.dateKey.equals(dateKey)))
              .get();
          if (anyToday.isNotEmpty) {
            await _db.into(_db.dailyMealLogs).insert(
                  DailyMealLogsCompanion.insert(
                    id: _uuid.v4(),
                    createdAt: now,
                    updatedAt: now,
                    dateKey: dateKey,
                    templateId: Value(savedTemplate.id),
                    title: title,
                    description: description,
                    calories: calories,
                    hour: hour,
                    minute: minute,
                    reminderEnabled: Value(reminderEnabled),
                    notificationId: savedTemplate.notificationId,
                    isCompleted: const Value(false),
                    isCustomForDay: const Value(false),
                    sortOrder: Value(hour * 60 + minute),
                  ),
                );
          }
        }
      }

      return _mapTemplate(savedTemplate);
    });
  }

  @override
  Future<DailyMealLogModel?> softDeleteDailyMealLog(String logId) async {
    final row = await (_db.select(_db.dailyMealLogs)
          ..where((t) => t.id.equals(logId)))
        .getSingleOrNull();
    if (row == null) return null;

    final now = DateTime.now();
    await (_db.update(_db.dailyMealLogs)..where((t) => t.id.equals(logId)))
        .write(
      DailyMealLogsCompanion(
        isDeleted: const Value(true),
        updatedAt: Value(now),
        isSynced: const Value(false),
      ),
    );
    return _mapLog(row);
  }

  @override
  Future<int?> softDeleteMealTemplate(
    String templateId, {
    String? alsoRemoveFromDateKey,
  }) async {
    final row = await (_db.select(_db.mealTemplates)
          ..where((t) => t.id.equals(templateId)))
        .getSingleOrNull();
    if (row == null) return null;

    final now = DateTime.now();
    await _db.transaction(() async {
      await (_db.update(_db.mealTemplates)
            ..where((t) => t.id.equals(templateId)))
          .write(
        MealTemplatesCompanion(
          isDeleted: const Value(true),
          updatedAt: Value(now),
          isSynced: const Value(false),
        ),
      );
      if (alsoRemoveFromDateKey != null) {
        await (_db.update(_db.dailyMealLogs)
              ..where((t) =>
                  t.dateKey.equals(alsoRemoveFromDateKey) &
                  t.templateId.equals(templateId) &
                  t.isDeleted.equals(false)))
            .write(
          DailyMealLogsCompanion(
            isDeleted: const Value(true),
            updatedAt: Value(now),
            isSynced: const Value(false),
          ),
        );
      }
    });
    return row.notificationId;
  }

  @override
  Future<void> replaceTemplates(
    List<PlannedMealSpec> specs, {
    required bool reminderEnabled,
    String? currentDateKey,
  }) async {
    final now = DateTime.now();
    await _db.transaction(() async {
      await (_db.update(_db.mealTemplates)
            ..where((t) => t.isDeleted.equals(false)))
          .write(
        MealTemplatesCompanion(
          isDeleted: const Value(true),
          updatedAt: Value(now),
          isSynced: const Value(false),
        ),
      );

      if (currentDateKey != null) {
        await (_db.update(_db.dailyMealLogs)
              ..where((t) =>
                  t.dateKey.equals(currentDateKey) &
                  t.isDeleted.equals(false)))
            .write(
          DailyMealLogsCompanion(
            isDeleted: const Value(true),
            updatedAt: Value(now),
            isSynced: const Value(false),
          ),
        );
      }

      await _db.batch((batch) {
        for (var i = 0; i < specs.length; i++) {
          final item = specs[i];
          final tplId = _uuid.v4();
          batch.insert(
            _db.mealTemplates,
            MealTemplatesCompanion.insert(
              id: tplId,
              createdAt: now,
              updatedAt: now,
              title: item.title,
              description: item.description,
              calories: item.calories,
              hour: item.hour,
              minute: item.minute,
              reminderEnabled: Value(reminderEnabled),
              notificationId: item.notificationId,
              sortOrder: Value(i),
            ),
          );
          if (currentDateKey != null) {
            batch.insert(
              _db.dailyMealLogs,
              DailyMealLogsCompanion.insert(
                id: _uuid.v4(),
                createdAt: now,
                updatedAt: now,
                dateKey: currentDateKey,
                templateId: Value(tplId),
                title: item.title,
                description: item.description,
                calories: item.calories,
                hour: item.hour,
                minute: item.minute,
                reminderEnabled: Value(reminderEnabled),
                notificationId: item.notificationId,
                isCompleted: const Value(false),
                isCustomForDay: const Value(false),
                sortOrder: Value(i),
              ),
            );
          }
        }
      });
    });
  }

  Future<int> _nextNotificationId() async {
    final tplMaxExpr = _db.mealTemplates.notificationId.max();
    final logMaxExpr = _db.dailyMealLogs.notificationId.max();
    final tplMax = await (_db.selectOnly(_db.mealTemplates)
          ..addColumns([tplMaxExpr]))
        .map((r) => r.read(tplMaxExpr) ?? 1000)
        .getSingle();
    final logMax = await (_db.selectOnly(_db.dailyMealLogs)
          ..addColumns([logMaxExpr]))
        .map((r) => r.read(logMaxExpr) ?? 1000)
        .getSingle();
    final currentMax = tplMax > logMax ? tplMax : logMax;
    return currentMax < 1100 ? 1100 : currentMax + 1;
  }

  MealTemplateModel _mapTemplate(MealTemplateRow row) {
    return MealTemplateModel(
      id: row.id,
      title: row.title,
      description: row.description,
      calories: row.calories,
      hour: row.hour,
      minute: row.minute,
      reminderEnabled: row.reminderEnabled,
      notificationId: row.notificationId,
      sortOrder: row.sortOrder,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
      isDeleted: row.isDeleted,
      isSynced: row.isSynced,
    );
  }

  DailyMealLogModel _mapLog(DailyMealLogRow row) {
    return DailyMealLogModel(
      id: row.id,
      dateKey: row.dateKey,
      templateId: row.templateId,
      title: row.title,
      description: row.description,
      calories: row.calories,
      hour: row.hour,
      minute: row.minute,
      reminderEnabled: row.reminderEnabled,
      notificationId: row.notificationId,
      isCompleted: row.isCompleted,
      completedAt: row.completedAt,
      isCustomForDay: row.isCustomForDay,
      sortOrder: row.sortOrder,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
      isDeleted: row.isDeleted,
      isSynced: row.isSynced,
    );
  }
}
