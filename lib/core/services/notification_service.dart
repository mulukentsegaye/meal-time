import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:meal_time/core/domain/models/hydration_models.dart';
import 'package:meal_time/core/domain/models/meal_models.dart';
import 'package:meal_time/core/utils/time_utils.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

/// Snapshot of current OS notification & exact-alarm permissions.
class NotificationPermissionStatus {
  const NotificationPermissionStatus({
    required this.notificationsGranted,
    required this.exactAlarmsGranted,
  });

  final bool notificationsGranted;
  final bool exactAlarmsGranted;

  bool get needsAction => !notificationsGranted || !exactAlarmsGranted;
}

/// Abstract notification scheduler so tests and UI remain decoupled from
/// platform-specific plugin calls.
abstract class NotificationService {
  Future<void> initialize();

  Future<NotificationPermissionStatus> getPermissionStatus();

  Future<NotificationPermissionStatus> requestPermissions();

  Future<void> showTestNotification();

  Future<void> scheduleDailyMealTemplateReminder(MealTemplateModel template);

  Future<void> scheduleOneTimeTodayMealReminder(DailyMealLogModel log);

  Future<void> scheduleHydrationWindowReminder(HydrationWindowModel window);

  Future<void> cancelNotification(int notificationId);

  Future<void> syncAllReminders({
    required List<MealTemplateModel> mealTemplates,
    required List<DailyMealLogModel> todayLogs,
    required List<HydrationWindowModel> hydrationWindows,
    required bool waterRemindersEnabled,
  });
}

/// Production implementation backed by [FlutterLocalNotificationsPlugin] and
/// local device timezone resolution via [FlutterTimezone].
class LocalNotificationService implements NotificationService {
  LocalNotificationService({FlutterLocalNotificationsPlugin? plugin})
      : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;

  static const _mealChannelId = 'meal_reminders_channel';
  static const _mealChannelName = 'Meal & Snack Reminders';
  static const _mealChannelDesc =
      'Daily reminders for structured calorie-surplus meals and snacks.';

  static const _waterChannelId = 'hydration_windows_channel';
  static const _waterChannelName = 'Hydration Window Reminders';
  static const _waterChannelDesc =
      'Scheduled water-window reminders outside the 30-min pre-meal buffer.';

  static const _testChannelId = 'test_notifications_channel';
  static const _testChannelName = 'Test Alerts';

  @override
  Future<void> initialize() async {
    if (_initialized) return;

    tz.initializeTimeZones();
    try {
      final tzInfo = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(tzInfo.identifier));
    } catch (_) {
      tz.setLocalLocation(tz.UTC);
    }

    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );
    const darwinSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: darwinSettings,
    );

    await _plugin.initialize(settings: initSettings);
    _initialized = true;
  }

  @override
  Future<NotificationPermissionStatus> getPermissionStatus() async {
    await initialize();
    if (kIsWeb) {
      return const NotificationPermissionStatus(
        notificationsGranted: true,
        exactAlarmsGranted: true,
      );
    }
    if (defaultTargetPlatform == TargetPlatform.android) {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      final notifEnabled = await android?.areNotificationsEnabled() ?? true;
      final exactEnabled =
          await android?.canScheduleExactNotifications() ?? true;
      return NotificationPermissionStatus(
        notificationsGranted: notifEnabled,
        exactAlarmsGranted: exactEnabled,
      );
    }
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      final ios = _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      final perms = await ios?.checkPermissions();
      final enabled = perms?.isEnabled ?? true;
      return NotificationPermissionStatus(
        notificationsGranted: enabled,
        exactAlarmsGranted: true,
      );
    }
    return const NotificationPermissionStatus(
      notificationsGranted: true,
      exactAlarmsGranted: true,
    );
  }

  @override
  Future<NotificationPermissionStatus> requestPermissions() async {
    await initialize();
    if (defaultTargetPlatform == TargetPlatform.android) {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      await android?.requestNotificationsPermission();
      final exactGranted =
          await android?.canScheduleExactNotifications() ?? true;
      if (!exactGranted) {
        await android?.requestExactAlarmsPermission();
      }
    } else if (defaultTargetPlatform == TargetPlatform.iOS) {
      final ios = _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      await ios?.requestPermissions(alert: true, badge: true, sound: true);
    }
    return getPermissionStatus();
  }

  @override
  Future<void> showTestNotification() async {
    await initialize();
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        _testChannelId,
        _testChannelName,
        channelDescription: 'Verifies local meal and hydration alerts.',
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
    );
    await _plugin.show(
      id: 999999,
      title: 'Meal Time Reminders Active',
      body: 'Your structured meal & hydration alerts are ready.',
      notificationDetails: details,
      payload: 'test',
    );
  }

  @override
  Future<void> scheduleDailyMealTemplateReminder(
    MealTemplateModel template,
  ) async {
    await initialize();
    if (!template.reminderEnabled || template.isDeleted) {
      await cancelNotification(template.notificationId);
      return;
    }
    final mode = await _androidScheduleMode();
    final scheduled = _nextDailyInstance(template.hour, template.minute);
    await _plugin.zonedSchedule(
      id: template.notificationId,
      title: '${template.title} · ~${template.calories} kcal',
      body: template.description,
      scheduledDate: scheduled,
      notificationDetails: _mealNotificationDetails(),
      androidScheduleMode: mode,
      matchDateTimeComponents: DateTimeComponents.time,
      payload: 'meal:${template.id}',
    );
  }

  @override
  Future<void> scheduleOneTimeTodayMealReminder(DailyMealLogModel log) async {
    await initialize();
    await cancelNotification(log.notificationId);
    if (!log.reminderEnabled || log.isDeleted || log.isCompleted) {
      return;
    }
    final now = tz.TZDateTime.now(tz.local);
    final todayTarget = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      log.hour,
      log.minute,
    );
    if (!todayTarget.isAfter(now)) {
      return;
    }
    final mode = await _androidScheduleMode();
    await _plugin.zonedSchedule(
      id: log.notificationId,
      title: '${log.title} · ~${log.calories} kcal',
      body: log.description,
      scheduledDate: todayTarget,
      notificationDetails: _mealNotificationDetails(),
      androidScheduleMode: mode,
      payload: 'meal_log:${log.id}',
    );
  }

  @override
  Future<void> scheduleHydrationWindowReminder(
    HydrationWindowModel window,
  ) async {
    await initialize();
    if (!window.reminderEnabled || window.isDeleted) {
      await cancelNotification(window.notificationId);
      return;
    }
    final mode = await _androidScheduleMode();
    final scheduled = _nextDailyInstance(window.startHour, window.startMinute);
    await _plugin.zonedSchedule(
      id: window.notificationId,
      title: 'Safe Water Window · ${window.targetMl} ml',
      body:
          '${window.label} — drink steadily now before the 30-min pre-meal buffer.',
      scheduledDate: scheduled,
      notificationDetails: _waterNotificationDetails(),
      androidScheduleMode: mode,
      matchDateTimeComponents: DateTimeComponents.time,
      payload: 'water:${window.id}',
    );
  }

  @override
  Future<void> cancelNotification(int notificationId) async {
    await initialize();
    await _plugin.cancel(id: notificationId);
  }

  @override
  Future<void> syncAllReminders({
    required List<MealTemplateModel> mealTemplates,
    required List<DailyMealLogModel> todayLogs,
    required List<HydrationWindowModel> hydrationWindows,
    required bool waterRemindersEnabled,
  }) async {
    await initialize();
    await _plugin.cancelAll();

    final customByTemplate = <String, DailyMealLogModel>{};
    final dayOnlyLogs = <DailyMealLogModel>[];

    for (final log in todayLogs) {
      if (log.isDeleted) continue;
      if (log.templateId == null) {
        dayOnlyLogs.add(log);
      } else if (log.isCustomForDay) {
        customByTemplate[log.templateId!] = log;
      }
    }

    for (final template in mealTemplates) {
      if (template.isDeleted) continue;
      final todayOverride = customByTemplate[template.id];
      if (todayOverride != null) {
        await scheduleOneTimeTodayMealReminder(todayOverride);
      } else {
        await scheduleDailyMealTemplateReminder(template);
      }
    }

    for (final log in dayOnlyLogs) {
      await scheduleOneTimeTodayMealReminder(log);
    }

    if (waterRemindersEnabled) {
      for (final window in hydrationWindows) {
        if (!window.isDeleted && window.reminderEnabled) {
          await scheduleHydrationWindowReminder(window);
        }
      }
    }
  }

  Future<AndroidScheduleMode> _androidScheduleMode() async {
    if (defaultTargetPlatform != TargetPlatform.android) {
      return AndroidScheduleMode.exactAllowWhileIdle;
    }
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    final canExact = await android?.canScheduleExactNotifications() ?? false;
    return canExact
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;
  }

  tz.TZDateTime _nextDailyInstance(int hour, int minute) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    if (!scheduled.isAfter(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }

  NotificationDetails _mealNotificationDetails() {
    return const NotificationDetails(
      android: AndroidNotificationDetails(
        _mealChannelId,
        _mealChannelName,
        channelDescription: _mealChannelDesc,
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
    );
  }

  NotificationDetails _waterNotificationDetails() {
    return const NotificationDetails(
      android: AndroidNotificationDetails(
        _waterChannelId,
        _waterChannelName,
        channelDescription: _waterChannelDesc,
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
      ),
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: false,
        presentSound: true,
      ),
    );
  }
}

/// Evaluates whether the user is currently in the 30-minute pre-meal buffer
/// before the next uncompleted meal.
WaterBufferStatus evaluateWaterBuffer({
  required List<DailyMealLogModel> todayLogs,
  required DateTime now,
}) {
  final upcoming = todayLogs
      .where((meal) => !meal.isCompleted && !meal.isDeleted)
      .toList()
    ..sort((a, b) => a.minutesFromMidnight.compareTo(b.minutesFromMidnight));

  for (final meal in upcoming) {
    final mealTime = DateTime(
      now.year,
      now.month,
      now.day,
      meal.hour,
      meal.minute,
    );
    final diff = mealTime.difference(now);
    if (diff.inSeconds >= 0 && diff.inSeconds <= 30 * 60) {
      final minsRemaining = diff.inSeconds == 0
          ? 1
          : (diff.inSeconds / 60).ceil().clamp(1, 30);
      return WaterBufferStatus(
        isHoldWindow: true,
        minutesUntilMeal: minsRemaining,
        nextMealTitle: meal.title,
      );
    }
  }

  return const WaterBufferStatus(isHoldWindow: false);
}

/// Formats meal time cleanly using [TimeUtils].
String formatMealTime(int hour, int minute) =>
    TimeUtils.formatTimeOfDay(hour, minute);
