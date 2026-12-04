import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:meal_time/core/data/repositories/drift_meal_repository.dart';
import 'package:meal_time/core/database/app_database.dart';
import 'package:meal_time/core/database/seed_data.dart';
import 'package:meal_time/core/domain/models/hydration_models.dart';
import 'package:meal_time/core/domain/models/meal_models.dart';
import 'package:meal_time/core/providers/app_providers.dart';
import 'package:meal_time/core/services/notification_service.dart';
import 'package:meal_time/core/utils/time_utils.dart';
import 'package:meal_time/main.dart';

class FakeNotificationService implements NotificationService {
  final Set<int> scheduledIds = {};
  final Set<int> canceledIds = {};
  bool testNotificationSent = false;

  @override
  Future<void> initialize() async {}

  @override
  Future<NotificationPermissionStatus> getPermissionStatus() async =>
      const NotificationPermissionStatus(
        notificationsGranted: true,
        exactAlarmsGranted: true,
      );

  @override
  Future<NotificationPermissionStatus> requestPermissions() async =>
      getPermissionStatus();

  @override
  Future<void> showTestNotification() async {
    testNotificationSent = true;
  }

  @override
  Future<void> scheduleDailyMealTemplateReminder(
    MealTemplateModel template,
  ) async {
    if (template.reminderEnabled && !template.isDeleted) {
      scheduledIds.add(template.notificationId);
    } else {
      canceledIds.add(template.notificationId);
    }
  }

  @override
  Future<void> scheduleOneTimeTodayMealReminder(DailyMealLogModel log) async {
    if (log.reminderEnabled && !log.isDeleted && !log.isCompleted) {
      scheduledIds.add(log.notificationId);
    } else {
      canceledIds.add(log.notificationId);
    }
  }

  @override
  Future<void> scheduleHydrationWindowReminder(
    HydrationWindowModel window,
  ) async {
    scheduledIds.add(window.notificationId);
  }

  @override
  Future<void> cancelNotification(int notificationId) async {
    scheduledIds.remove(notificationId);
    canceledIds.add(notificationId);
  }

  @override
  Future<void> syncAllReminders({
    required List<MealTemplateModel> mealTemplates,
    required List<DailyMealLogModel> todayLogs,
    required List<HydrationWindowModel> hydrationWindows,
    required bool waterRemindersEnabled,
  }) async {
    scheduledIds.clear();
    for (final t in mealTemplates) {
      if (!t.isDeleted && t.reminderEnabled) {
        scheduledIds.add(t.notificationId);
      }
    }
  }
}

void main() {
  GoogleFonts.config.allowRuntimeFetching = false;

  group('TimeUtils & Water Buffer Logic', () {
    test('calculates BMI accurately for 185cm and 53.0kg', () {
      final bmi = TimeUtils.calculateBmi(heightCm: 185, weightKg: 53.0);
      expect(bmi, closeTo(15.49, 0.05));
    });

    test('evaluateWaterBuffer triggers amber hold within 30 min of next meal', () {
      final now = DateTime(2026, 12, 4, 12, 40);
      final meals = [
        DailyMealLogModel(
          id: '1',
          dateKey: '2026-12-04',
          title: 'Lunch (Cafe)',
          description: 'Injera with shiro',
          calories: 550,
          hour: 13,
          minute: 0,
          reminderEnabled: true,
          notificationId: 1003,
          isCompleted: false,
          sortOrder: 2,
          createdAt: now,
          updatedAt: now,
        ),
      ];

      final status = evaluateWaterBuffer(todayLogs: meals, now: now);
      expect(status.isHoldWindow, isTrue);
      expect(status.minutesUntilMeal, 20);
      expect(status.pillText, 'Hold water — meal in 20 min');

      final afterMealChecked = [
        meals.first.copyWith(isCompleted: true),
      ];
      final safeStatus =
          evaluateWaterBuffer(todayLogs: afterMealChecked, now: now);
      expect(safeStatus.isHoldWindow, isFalse);
      expect(safeStatus.pillText, 'Safe window to hydrate');
    });

    test('evaluateWaterBuffer returns safe window outside 30-min buffer', () {
      final now = DateTime(2026, 12, 4, 11, 45);
      final meals = [
        DailyMealLogModel(
          id: '1',
          dateKey: '2026-12-04',
          title: 'Lunch (Cafe)',
          description: 'Injera with shiro',
          calories: 550,
          hour: 13,
          minute: 0,
          reminderEnabled: true,
          notificationId: 1003,
          isCompleted: false,
          sortOrder: 2,
          createdAt: now,
          updatedAt: now,
        ),
      ];

      final status = evaluateWaterBuffer(todayLogs: meals, now: now);
      expect(status.isHoldWindow, isFalse);
      expect(status.pillText, 'Safe window to hydrate');
    });
  });

  group('Repository Persistence & Sync Metadata', () {
    test('Today-only edit preserves default template; every-day edit updates both',
        () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      try {
        final repo = DriftMealRepository(db);
        const dateKey = '2026-12-04';
        await repo.ensureDailyLogsForDate(dateKey);

        final initialLogs = await repo.getDailyLogs(dateKey);
        final breakfast = initialLogs.first;
        expect(breakfast.calories, 650);

        // Save for Today Only
        final todayEdited = await repo.saveMealForTodayOnly(
          logId: breakfast.id,
          dateKey: dateKey,
          title: 'Breakfast Special',
          description: 'Firfir + extra egg',
          calories: 720,
          hour: 8,
          minute: 15,
          reminderEnabled: true,
        );
        expect(todayEdited.isCustomForDay, isTrue);
        expect(todayEdited.isSynced, isFalse);

        final templatesAfterTodayEdit = await repo.getTemplates();
        expect(templatesAfterTodayEdit.first.title, 'Breakfast (Cafe + Dorm)');
        expect(templatesAfterTodayEdit.first.calories, 650);

        // Update Default for Every Day
        final updatedTpl = await repo.saveMealAsDefaultEveryDay(
          templateId: breakfast.templateId,
          sourceLogId: breakfast.id,
          dateKey: dateKey,
          title: 'Breakfast Updated',
          description: 'Oats + peanut butter + banana',
          calories: 700,
          hour: 7,
          minute: 45,
          reminderEnabled: false,
        );
        expect(updatedTpl.calories, 700);
        expect(updatedTpl.reminderEnabled, isFalse);

        final logsAfterDefaultEdit = await repo.getDailyLogs(dateKey);
        expect(logsAfterDefaultEdit.first.title, 'Breakfast Updated');
        expect(logsAfterDefaultEdit.first.isCustomForDay, isFalse);

        // Soft delete keeps record in SQLite with isDeleted = true
        await repo.softDeleteDailyMealLog(breakfast.id);
        final activeLogs = await repo.getDailyLogs(dateKey);
        expect(activeLogs.length, 5);
        final allRows = await db.select(db.dailyMealLogs).get();
        expect(allRows.length, 6);
        expect(allRows.where((r) => r.isDeleted).length, 1);
      } finally {
        await db.close();
      }
    });
  });

  group('Seeded Database & UI Integration', () {
    testWidgets(
        'seeds 6 meals (2900 kcal), 6 water windows (3300 ml), and renders 3 tabs',
        (tester) async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      final fakeNotifs = FakeNotificationService();

      try {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appDatabaseProvider.overrideWithValue(db),
              notificationServiceProvider.overrideWithValue(fakeNotifs),
              nowTickerProvider.overrideWith(
                (ref) => Stream.value(DateTime(2026, 12, 4, 9, 15)),
              ),
            ],
            child: const MealTimeApp(),
          ),
        );

        await tester.pumpAndSettle();

        // Verify Today screen & seeded data
        expect(find.text('Today'), findsWidgets);
        expect(find.text('Daily Calories'), findsOneWidget);
        expect(find.text('Hydration'), findsOneWidget);
        expect(find.text('Safe window to hydrate'), findsOneWidget);
        expect(find.text('Breakfast (Cafe + Dorm)'), findsOneWidget);

        // Verify seeded totals in DB
        final templates = await db.select(db.mealTemplates).get();
        expect(templates.length, 6);
        expect(templates.fold<int>(0, (s, m) => s + m.calories), 2900);

        final windows = await db.select(db.hydrationWindows).get();
        expect(windows.length, 6);
        expect(
          windows.fold<int>(0, (s, w) => s + w.targetMl),
          SeedData.dailyWaterGoalMl,
        );

        final exercises = await db.select(db.workoutExercises).get();
        expect(exercises.length, 6);

        // Tap +250 ml water button
        await tester.tap(find.text('+250 ml'));
        await tester.pumpAndSettle();
        expect(find.text('250'), findsOneWidget);

        // Switch to Routine tab
        await tester.tap(find.text('Routine'));
        await tester.pumpAndSettle();
        expect(find.text('Default Meal Schedule'), findsOneWidget);

        // Switch to Workout sub-tab
        await tester.tap(find.text('Workout (M/W/F)'));
        await tester.pumpAndSettle();
        expect(find.text('Incline Chair Pushups'), findsOneWidget);

        // Switch to Progress tab
        await tester.tap(find.text('Progress'));
        await tester.pumpAndSettle();
        expect(find.text('Baseline & BMI'), findsOneWidget);
        expect(find.text('53.0 kg'), findsWidgets);
        expect(find.text('15.5'), findsOneWidget);
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
        await db.close();
      }
    });
  });
}
