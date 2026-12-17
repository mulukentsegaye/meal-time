import 'package:meal_time/core/domain/models/meal_models.dart';
import 'package:meal_time/core/domain/services/routine_plan_builder.dart';

/// Abstract contract for meal templates and daily meal logs.
///
/// Designed for local-first SQLite persistence with sync-ready metadata so a
/// remote backend can plug in behind this interface without UI changes.
abstract class MealRepository {
  Stream<List<MealTemplateModel>> watchTemplates();

  Future<List<MealTemplateModel>> getTemplates();

  Stream<List<DailyMealLogModel>> watchDailyLogs(String dateKey);

  Stream<List<DailyMealLogModel>> watchTemplateLogs(String templateId);

  Future<List<DailyMealLogModel>> getDailyLogs(String dateKey);

  Future<void> ensureDailyLogsForDate(String dateKey);

  Future<void> toggleMealCompleted(String logId, bool isCompleted);

  /// Updates an existing daily log or inserts a new today-only log.
  /// Returns the persisted [DailyMealLogModel].
  Future<DailyMealLogModel> saveMealForTodayOnly({
    String? logId,
    required String dateKey,
    required String title,
    required String description,
    required int calories,
    required int hour,
    required int minute,
    required bool reminderEnabled,
  });

  /// Creates or updates a recurring [MealTemplateModel] and updates today's log
  /// for [dateKey] if present (or creates it if adding a new template).
  /// Returns the persisted [MealTemplateModel].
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
  });

  /// Soft-deletes a single daily log entry and returns it for notification cleanup.
  Future<DailyMealLogModel?> softDeleteDailyMealLog(String logId);

  /// Soft-deletes a recurring template (and optionally its log on [dateKey]).
  /// Returns the canceled template's notification ID if found.
  Future<int?> softDeleteMealTemplate(
    String templateId, {
    String? alsoRemoveFromDateKey,
  });

  /// Replaces recurring templates (and refreshes today's logs if [currentDateKey]
  /// is supplied) with the provided [specs].
  Future<void> replaceTemplates(
    List<PlannedMealSpec> specs, {
    required bool reminderEnabled,
    String? currentDateKey,
  });
}
