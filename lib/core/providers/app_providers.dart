import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meal_time/core/data/repositories/drift_hydration_repository.dart';
import 'package:meal_time/core/data/repositories/drift_meal_repository.dart';
import 'package:meal_time/core/data/repositories/drift_weight_repository.dart';
import 'package:meal_time/core/data/repositories/drift_workout_repository.dart';
import 'package:meal_time/core/database/app_database.dart';
import 'package:meal_time/core/domain/models/hydration_models.dart';
import 'package:meal_time/core/domain/models/meal_models.dart';
import 'package:meal_time/core/domain/models/progress_models.dart';
import 'package:meal_time/core/domain/models/workout_models.dart';
import 'package:meal_time/core/domain/repositories/hydration_repository.dart';
import 'package:meal_time/core/domain/repositories/meal_repository.dart';
import 'package:meal_time/core/domain/repositories/weight_repository.dart';
import 'package:meal_time/core/domain/repositories/workout_repository.dart';
import 'package:meal_time/core/services/notification_service.dart';
import 'package:meal_time/core/utils/time_utils.dart';

// ---------------------------------------------------------------------------
// Core infrastructure & repositories
// ---------------------------------------------------------------------------

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final mealRepositoryProvider = Provider<MealRepository>((ref) {
  return DriftMealRepository(ref.watch(appDatabaseProvider));
});

final hydrationRepositoryProvider = Provider<HydrationRepository>((ref) {
  return DriftHydrationRepository(ref.watch(appDatabaseProvider));
});

final workoutRepositoryProvider = Provider<WorkoutRepository>((ref) {
  return DriftWorkoutRepository(ref.watch(appDatabaseProvider));
});

final weightRepositoryProvider = Provider<WeightRepository>((ref) {
  return DriftWeightRepository(ref.watch(appDatabaseProvider));
});

final notificationServiceProvider = Provider<NotificationService>((ref) {
  return LocalNotificationService();
});

// ---------------------------------------------------------------------------
// Live clock & calendar date key
// ---------------------------------------------------------------------------

final nowTickerProvider = StreamProvider<DateTime>((ref) {
  final controller = StreamController<DateTime>();
  controller.add(DateTime.now());
  final timer = Timer.periodic(const Duration(seconds: 15), (_) {
    if (!controller.isClosed) {
      controller.add(DateTime.now());
    }
  });
  ref.onDispose(() {
    timer.cancel();
    controller.close();
  });
  return controller.stream;
});

final currentTimeProvider = Provider<DateTime>((ref) {
  return ref.watch(nowTickerProvider).asData?.value ?? DateTime.now();
});

final todayDateKeyProvider = Provider<String>((ref) {
  final now = ref.watch(currentTimeProvider);
  return TimeUtils.toDateKey(now);
});

// ---------------------------------------------------------------------------
// Reactive data streams
// ---------------------------------------------------------------------------

final userProfileProvider = StreamProvider<UserProfileModel?>((ref) {
  return ref.watch(weightRepositoryProvider).watchProfile();
});

final mealTemplatesProvider = StreamProvider<List<MealTemplateModel>>((ref) {
  return ref.watch(mealRepositoryProvider).watchTemplates();
});

final todayMealLogsProvider =
    StreamProvider<List<DailyMealLogModel>>((ref) async* {
  final dateKey = ref.watch(todayDateKeyProvider);
  final repo = ref.watch(mealRepositoryProvider);
  await repo.ensureDailyLogsForDate(dateKey);
  yield* repo.watchDailyLogs(dateKey);
});

final hydrationWindowsProvider =
    StreamProvider<List<HydrationWindowModel>>((ref) {
  return ref.watch(hydrationRepositoryProvider).watchWindows();
});

final todayHydrationLogsProvider = StreamProvider<List<HydrationLogModel>>((ref) {
  final dateKey = ref.watch(todayDateKeyProvider);
  return ref.watch(hydrationRepositoryProvider).watchDailyLogs(dateKey);
});

final waterBufferStatusProvider = Provider<WaterBufferStatus>((ref) {
  final now = ref.watch(currentTimeProvider);
  final meals = ref.watch(todayMealLogsProvider).asData?.value ?? const [];
  return evaluateWaterBuffer(todayLogs: meals, now: now);
});

final workoutExercisesProvider =
    StreamProvider<List<WorkoutExerciseModel>>((ref) {
  return ref.watch(workoutRepositoryProvider).watchExercises();
});

final todayWorkoutSetLogsProvider =
    StreamProvider<List<WorkoutSetLogModel>>((ref) {
  final dateKey = ref.watch(todayDateKeyProvider);
  return ref.watch(workoutRepositoryProvider).watchSetLogsForDate(dateKey);
});

final weightEntriesProvider = StreamProvider<List<WeightEntryModel>>((ref) {
  return ref.watch(weightRepositoryProvider).watchWeightEntries();
});

final consistencySummaryProvider = StreamProvider<ConsistencySummary>((ref) {
  final dateKey = ref.watch(todayDateKeyProvider);
  final anchor = TimeUtils.fromDateKey(dateKey);
  return ref.watch(weightRepositoryProvider).watchConsistencySummary(anchor);
});

/// Read-only reactive meal logs for any arbitrary calendar date key (`yyyy-MM-dd`).
final dailyMealLogsByDateProvider =
    StreamProvider.family<List<DailyMealLogModel>, String>((ref, dateKey) {
  return ref.watch(mealRepositoryProvider).watchDailyLogs(dateKey);
});

/// Reactive hydration intake logs for any arbitrary calendar date key.
final dailyHydrationLogsByDateProvider =
    StreamProvider.family<List<HydrationLogModel>, String>((ref, dateKey) {
  return ref.watch(hydrationRepositoryProvider).watchDailyLogs(dateKey);
});

/// Reactive workout set logs for any arbitrary calendar date key.
final dailyWorkoutLogsByDateProvider =
    StreamProvider.family<List<WorkoutSetLogModel>, String>((ref, dateKey) {
  return ref.watch(workoutRepositoryProvider).watchSetLogsForDate(dateKey);
});

/// Completed workout set logs across all dates for a specific exercise.
final exerciseHistoryProvider =
    StreamProvider.family<List<WorkoutSetLogModel>, String>((ref, exerciseId) {
  return ref.watch(workoutRepositoryProvider).watchExerciseHistory(exerciseId);
});

/// All completed workout set logs across all exercises and dates.
final completedWorkoutHistoryProvider =
    StreamProvider<List<WorkoutSetLogModel>>((ref) {
  return ref.watch(workoutRepositoryProvider).watchCompletedSetLogs();
});

/// Historical daily log instances associated with a meal template.
final mealTemplateLogsProvider =
    StreamProvider.family<List<DailyMealLogModel>, String>((ref, templateId) {
  return ref.watch(mealRepositoryProvider).watchTemplateLogs(templateId);
});

// ---------------------------------------------------------------------------
// Navigation & interactive state notifiers (Riverpod 3 Notifier API)
// ---------------------------------------------------------------------------

final selectedTabProvider =
    NotifierProvider<SelectedTabNotifier, int>(SelectedTabNotifier.new);

class SelectedTabNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void setTab(int index) {
    state = index;
  }
}

final routineSubTabProvider =
    NotifierProvider<RoutineSubTabNotifier, int>(RoutineSubTabNotifier.new);

class RoutineSubTabNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void setSubTab(int index) {
    state = index;
  }
}

final permissionStatusProvider = AsyncNotifierProvider<PermissionStatusNotifier,
    NotificationPermissionStatus>(
  PermissionStatusNotifier.new,
);

class PermissionStatusNotifier
    extends AsyncNotifier<NotificationPermissionStatus> {
  @override
  Future<NotificationPermissionStatus> build() async {
    final service = ref.watch(notificationServiceProvider);
    return service.getPermissionStatus();
  }

  Future<void> refresh() async {
    final service = ref.read(notificationServiceProvider);
    state = AsyncData(await service.getPermissionStatus());
  }

  Future<NotificationPermissionStatus> requestPermissions() async {
    final service = ref.read(notificationServiceProvider);
    final updated = await service.requestPermissions();
    state = AsyncData(updated);
    await ref.read(mealTimeControllerProvider).syncAllReminders();
    return updated;
  }
}

// ---------------------------------------------------------------------------
// Built-in 60s / 90s Workout Rest Timer
// ---------------------------------------------------------------------------

class RestTimerState {
  const RestTimerState({
    required this.presetSeconds,
    required this.remainingSeconds,
    required this.isRunning,
    required this.isVisible,
    required this.completedJustNow,
  });

  const RestTimerState.initial()
      : presetSeconds = 60,
        remainingSeconds = 60,
        isRunning = false,
        isVisible = false,
        completedJustNow = false;

  final int presetSeconds;
  final int remainingSeconds;
  final bool isRunning;
  final bool isVisible;
  final bool completedJustNow;

  double get progress =>
      presetSeconds <= 0 ? 0 : (remainingSeconds / presetSeconds).clamp(0.0, 1.0);

  RestTimerState copyWith({
    int? presetSeconds,
    int? remainingSeconds,
    bool? isRunning,
    bool? isVisible,
    bool? completedJustNow,
  }) {
    return RestTimerState(
      presetSeconds: presetSeconds ?? this.presetSeconds,
      remainingSeconds: remainingSeconds ?? this.remainingSeconds,
      isRunning: isRunning ?? this.isRunning,
      isVisible: isVisible ?? this.isVisible,
      completedJustNow: completedJustNow ?? this.completedJustNow,
    );
  }
}

final restTimerProvider =
    NotifierProvider<RestTimerNotifier, RestTimerState>(RestTimerNotifier.new);

class RestTimerNotifier extends Notifier<RestTimerState> {
  Timer? _timer;

  @override
  RestTimerState build() {
    ref.onDispose(() => _timer?.cancel());
    return const RestTimerState.initial();
  }

  void showAndStart({int? presetSeconds}) {
    final duration = presetSeconds ?? state.presetSeconds;
    _timer?.cancel();
    state = RestTimerState(
      presetSeconds: duration,
      remainingSeconds: duration,
      isRunning: true,
      isVisible: true,
      completedJustNow: false,
    );
    _startTicker();
  }

  void togglePreset(int seconds) {
    _timer?.cancel();
    state = RestTimerState(
      presetSeconds: seconds,
      remainingSeconds: seconds,
      isRunning: false,
      isVisible: true,
      completedJustNow: false,
    );
  }

  void togglePlayPause() {
    if (!state.isVisible) {
      showAndStart();
      return;
    }
    if (state.isRunning) {
      _timer?.cancel();
      state = state.copyWith(isRunning: false);
    } else {
      final startFrom = state.remainingSeconds <= 0
          ? state.presetSeconds
          : state.remainingSeconds;
      state = state.copyWith(
        remainingSeconds: startFrom,
        isRunning: true,
        completedJustNow: false,
      );
      _startTicker();
    }
  }

  void reset() {
    _timer?.cancel();
    state = state.copyWith(
      remainingSeconds: state.presetSeconds,
      isRunning: false,
      completedJustNow: false,
    );
  }

  void open() {
    state = state.copyWith(isVisible: true, completedJustNow: false);
  }

  void dismiss() {
    _timer?.cancel();
    state = const RestTimerState.initial();
  }

  void _startTicker() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (state.remainingSeconds <= 1) {
        timer.cancel();
        state = state.copyWith(
          remainingSeconds: 0,
          isRunning: false,
          completedJustNow: true,
        );
      } else {
        state = state.copyWith(
          remainingSeconds: state.remainingSeconds - 1,
          completedJustNow: false,
        );
      }
    });
  }
}

// ---------------------------------------------------------------------------
// Application Coordinator (Domain mutations + Notification synchronization)
// ---------------------------------------------------------------------------

final appBootstrapProvider = FutureProvider<void>((ref) async {
  final controller = ref.read(mealTimeControllerProvider);
  await controller.initializeApp();
});

final mealTimeControllerProvider = Provider<MealTimeController>((ref) {
  return MealTimeController(ref);
});

class MealTimeController {
  MealTimeController(this._ref);

  final Ref _ref;

  MealRepository get _meals => _ref.read(mealRepositoryProvider);
  HydrationRepository get _hydration => _ref.read(hydrationRepositoryProvider);
  WorkoutRepository get _workout => _ref.read(workoutRepositoryProvider);
  WeightRepository get _weight => _ref.read(weightRepositoryProvider);
  NotificationService get _notifications => _ref.read(notificationServiceProvider);
  String get _todayKey => _ref.read(todayDateKeyProvider);

  Future<void> initializeApp() async {
    await _notifications.initialize();
    final profile = await _weight.getProfile();
    if (profile == null || !profile.onboardingCompleted) return;
    await _meals.ensureDailyLogsForDate(_todayKey);
    await syncAllReminders();
  }

  Future<void> completeOnboarding(OnboardingInput input) async {
    await _weight.completeOnboarding(input, todayDateKey: _todayKey);
    if (input.mealRemindersEnabled || input.waterRemindersEnabled) {
      await _ref.read(permissionStatusProvider.notifier).requestPermissions();
    }
    await syncAllReminders();
  }

  Future<void> reopenOnboarding() async {
    await _weight.reopenOnboarding();
  }

  Future<void> syncAllReminders() async {
    final profile = await _weight.getProfile();
    if (profile == null || !profile.onboardingCompleted) return;
    final templates = await _meals.getTemplates();
    final todayLogs = await _meals.getDailyLogs(_todayKey);
    final windows = await _hydration.getWindows();
    await _notifications.syncAllReminders(
      mealTemplates: templates,
      todayLogs: todayLogs,
      hydrationWindows: windows,
      waterRemindersEnabled: profile.waterRemindersEnabled,
    );
  }

  Future<void> toggleMealCompleted(DailyMealLogModel log) async {
    final nextState = !log.isCompleted;
    await _meals.toggleMealCompleted(log.id, nextState);
  }

  Future<void> saveMeal({
    DailyMealLogModel? existingLog,
    MealTemplateModel? existingTemplate,
    required bool applyEveryDay,
    required String title,
    required String description,
    required int calories,
    required int hour,
    required int minute,
    required bool reminderEnabled,
  }) async {
    if (applyEveryDay) {
      final savedTemplate = await _meals.saveMealAsDefaultEveryDay(
        templateId: existingTemplate?.id ?? existingLog?.templateId,
        sourceLogId: existingLog?.id,
        dateKey: _todayKey,
        title: title,
        description: description,
        calories: calories,
        hour: hour,
        minute: minute,
        reminderEnabled: reminderEnabled,
      );
      await _notifications.scheduleDailyMealTemplateReminder(savedTemplate);
    } else {
      final savedLog = await _meals.saveMealForTodayOnly(
        logId: existingLog?.id,
        dateKey: _todayKey,
        title: title,
        description: description,
        calories: calories,
        hour: hour,
        minute: minute,
        reminderEnabled: reminderEnabled,
      );
      await _notifications.scheduleOneTimeTodayMealReminder(savedLog);
    }
  }

  Future<void> deleteMealLogForToday(DailyMealLogModel log) async {
    final deleted = await _meals.softDeleteDailyMealLog(log.id);
    if (deleted != null) {
      await _notifications.cancelNotification(deleted.notificationId);
    }
  }

  Future<void> deleteMealTemplateEveryDay(
    String templateId, {
    bool alsoRemoveFromToday = true,
  }) async {
    final notifId = await _meals.softDeleteMealTemplate(
      templateId,
      alsoRemoveFromDateKey: alsoRemoveFromToday ? _todayKey : null,
    );
    if (notifId != null) {
      await _notifications.cancelNotification(notifId);
    }
  }

  Future<void> toggleTemplateReminder(
    MealTemplateModel template,
    bool enabled,
  ) async {
    final updated = await _meals.saveMealAsDefaultEveryDay(
      templateId: template.id,
      dateKey: _todayKey,
      title: template.title,
      description: template.description,
      calories: template.calories,
      hour: template.hour,
      minute: template.minute,
      reminderEnabled: enabled,
    );
    await _notifications.scheduleDailyMealTemplateReminder(updated);
  }

  Future<void> addWater(int amountMl, {String? windowId}) async {
    await _hydration.addIntake(
      dateKey: _todayKey,
      amountMl: amountMl,
      windowId: windowId,
    );
  }

  Future<void> undoLastWater() async {
    await _hydration.undoLastIntake(_todayKey);
  }

  Future<void> toggleWaterReminders(bool enabled) async {
    await _weight.setWaterRemindersEnabled(enabled);
    await syncAllReminders();
  }

  Future<void> toggleHydrationWindowReminder(
    HydrationWindowModel window,
    bool enabled,
  ) async {
    final updated = await _hydration.toggleWindowReminder(window.id, enabled);
    final profile = await _weight.getProfile();
    if (updated != null &&
        (profile?.waterRemindersEnabled ?? false) &&
        updated.reminderEnabled) {
      await _notifications.scheduleHydrationWindowReminder(updated);
    } else if (updated != null) {
      await _notifications.cancelNotification(updated.notificationId);
    }
  }

  Future<void> toggleWorkoutEnabled(bool enabled) async {
    await _weight.setWorkoutEnabled(enabled);
    if (enabled) {
      await _workout.seedBeginnerWorkoutIfEmpty();
    }
  }

  Future<void> enableBeginnerWorkout() async {
    await _weight.setWorkoutEnabled(true);
    await _workout.seedBeginnerWorkoutIfEmpty();
  }
}
