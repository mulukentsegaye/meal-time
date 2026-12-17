import 'package:meal_time/core/domain/models/hydration_models.dart';
import 'package:meal_time/core/domain/services/routine_plan_builder.dart';

/// Abstract contract for smart hydration windows and daily intake logs.
abstract class HydrationRepository {
  Stream<List<HydrationWindowModel>> watchWindows();

  Future<List<HydrationWindowModel>> getWindows();

  Stream<List<HydrationLogModel>> watchDailyLogs(String dateKey);

  Future<void> addIntake({
    required String dateKey,
    required int amountMl,
    String? windowId,
  });

  Future<void> undoLastIntake(String dateKey);

  Future<void> softDeleteLog(String logId);

  Future<HydrationWindowModel?> toggleWindowReminder(
    String windowId,
    bool enabled,
  );

  Future<void> replaceWindows(List<PlannedHydrationWindowSpec> specs);
}
