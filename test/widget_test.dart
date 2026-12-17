import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:meal_time/core/data/repositories/drift_hydration_repository.dart';
import 'package:meal_time/core/data/repositories/drift_meal_repository.dart';
import 'package:meal_time/core/data/repositories/drift_weight_repository.dart';
import 'package:meal_time/core/data/repositories/drift_workout_repository.dart';
import 'package:meal_time/core/database/app_database.dart';
import 'package:meal_time/core/domain/models/hydration_models.dart';
import 'package:meal_time/core/domain/models/meal_models.dart';
import 'package:meal_time/core/domain/models/progress_models.dart';
import 'package:meal_time/core/domain/services/routine_plan_builder.dart';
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

  group('TimeUtils, Water Buffer & Plan Builder', () {
    test('calculates BMI accurately', () {
      final bmi = TimeUtils.calculateBmi(heightCm: 178, weightKg: 68.0);
      expect(bmi, closeTo(21.46, 0.05));
    });

    test('evaluateWaterBuffer triggers amber hold within 30 min of next meal', () {
      final now = DateTime(2026, 12, 4, 12, 40);
      final meals = [
        DailyMealLogModel(
          id: '1',
          dateKey: '2026-12-04',
          title: 'Lunch',
          description: 'Balanced plate',
          calories: 650,
          hour: 13,
          minute: 0,
          reminderEnabled: true,
          notificationId: 1002,
          isCompleted: false,
          sortOrder: 1,
          createdAt: now,
          updatedAt: now,
        ),
      ];

      final status = evaluateWaterBuffer(todayLogs: meals, now: now);
      expect(status.isHoldWindow, isTrue);
      expect(status.minutesUntilMeal, 20);
      expect(status.pillText, 'Hold water — meal in 20 min');

      final afterMealChecked = [meals.first.copyWith(isCompleted: true)];
      final safeStatus =
          evaluateWaterBuffer(todayLogs: afterMealChecked, now: now);
      expect(safeStatus.isHoldWindow, isFalse);
      expect(safeStatus.pillText, 'Safe window to hydrate');
    });

    test('TimeUtils formats buffer windows, counts, and BMI weights', () {
      expect(TimeUtils.formatCount(2900), '2,900');
      expect(TimeUtils.formatCount(650), '650');
      expect(TimeUtils.formatPreMealBufferWindow(13, 0), '12:30 PM – 01:00 PM');
      final minHealthy = TimeUtils.weightForBmi(heightCm: 180, bmi: 18.5);
      expect(minHealthy, closeTo(59.94, 0.05));
    });

    test('RoutinePlanBuilder builds exact calorie & water totals from user input',
        () {
      const input = OnboardingInput(
        heightCm: 178,
        weightKg: 68,
        goal: UserGoal.muscleBuild,
        dailyCalorieTarget: 2650,
        dailyWaterGoalMl: 2800,
        mealsPerDay: 4,
        firstMealHour: 8,
        firstMealMinute: 30,
        workoutEnabled: true,
        mealRemindersEnabled: true,
        waterRemindersEnabled: false,
      );

      final meals = RoutinePlanBuilder.buildMeals(input);
      expect(meals.length, 4);
      expect(meals.first.hour, 8);
      expect(meals.first.minute, 30);
      expect(meals.fold<int>(0, (s, m) => s + m.calories), 2650);

      final windows = RoutinePlanBuilder.buildHydrationWindows(input, meals);
      expect(windows.isNotEmpty, isTrue);
      expect(windows.fold<int>(0, (s, w) => s + w.targetMl), 2800);

      final sevenMeals = RoutinePlanBuilder.buildMeals(
        const OnboardingInput(
          heightCm: 178,
          weightKg: 68,
          goal: UserGoal.custom,
          dailyCalorieTarget: 2800,
          dailyWaterGoalMl: 2800,
          mealsPerDay: 7,
          firstMealHour: 7,
          firstMealMinute: 30,
          workoutEnabled: true,
          workoutDays: [2, 4, 6],
          mealRemindersEnabled: true,
          waterRemindersEnabled: false,
        ),
      );
      expect(sevenMeals.length, 7);
      expect(sevenMeals.fold<int>(0, (s, m) => s + m.calories), 2800);
    });
  });

  group('Repository Persistence & Onboarding', () {
    test('fresh DB starts empty; onboarding creates personalized plan & sync fields',
        () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      try {
        final weightRepo = DriftWeightRepository(db);
        final mealRepo = DriftMealRepository(db);
        const dateKey = '2026-12-04';

        expect(await weightRepo.getProfile(), isNull);
        expect(await mealRepo.getTemplates(), isEmpty);

        const input = OnboardingInput(
          heightCm: 175,
          weightKg: 62.5,
          goal: UserGoal.weightGain,
          dailyCalorieTarget: 2600,
          dailyWaterGoalMl: 2700,
          mealsPerDay: 5,
          firstMealHour: 8,
          firstMealMinute: 0,
          workoutEnabled: false,
          mealRemindersEnabled: true,
          waterRemindersEnabled: false,
        );

        final profile =
            await weightRepo.completeOnboarding(input, todayDateKey: dateKey);
        expect(profile.onboardingCompleted, isTrue);
        expect(profile.heightCm, 175);
        expect(profile.startingWeightKg, 62.5);
        expect(profile.dailyWaterGoalMl, 2700);
        expect(profile.workoutEnabled, isFalse);

        final logs = await mealRepo.getDailyLogs(dateKey);
        expect(logs.length, 5);
        expect(logs.fold<int>(0, (s, m) => s + m.calories), 2600);

        // Save for Today Only keeps template intact
        final firstMeal = logs.first;
        final todayEdited = await mealRepo.saveMealForTodayOnly(
          logId: firstMeal.id,
          dateKey: dateKey,
          title: 'Custom Breakfast',
          description: 'Oats + honey + eggs',
          calories: 700,
          hour: 8,
          minute: 15,
          reminderEnabled: true,
        );
        expect(todayEdited.isCustomForDay, isTrue);
        expect(todayEdited.isSynced, isFalse);

        final templates = await mealRepo.getTemplates();
        expect(templates.first.title, 'Breakfast');

        // Soft delete preserves tombstone row
        await mealRepo.softDeleteDailyMealLog(firstMeal.id);
        final activeLogs = await mealRepo.getDailyLogs(dateKey);
        expect(activeLogs.length, 4);
        final allRows = await db.select(db.dailyMealLogs).get();
        expect(allRows.where((r) => r.isDeleted).length, 1);

        // Update weigh-in & delete individual hydration log
        final hydrationRepo = DriftHydrationRepository(db);
        final workoutRepo = DriftWorkoutRepository(db);
        await hydrationRepo.addIntake(dateKey: dateKey, amountMl: 300);
        final hLogs = await hydrationRepo.watchDailyLogs(dateKey).first;
        expect(hLogs.length, 1);
        await hydrationRepo.softDeleteLog(hLogs.first.id);
        expect(await hydrationRepo.watchDailyLogs(dateKey).first, isEmpty);

        await weightRepo.addWeightEntry(
          weightKg: 63.2,
          recordedAt: DateTime(2026, 12, 6, 8, 0),
          note: 'Initial note',
        );
        final weights = await weightRepo.watchWeightEntries().first;
        final added = weights.last;
        await weightRepo.updateWeightEntry(
          id: added.id,
          weightKg: 63.8,
          recordedAt: added.recordedAt,
          note: 'Updated morning weigh-in',
        );
        final refreshedWeights = await weightRepo.watchWeightEntries().first;
        expect(refreshedWeights.last.weightKg, 63.8);
        expect(refreshedWeights.last.note, 'Updated morning weigh-in');

        await workoutRepo.seedBeginnerWorkoutIfEmpty();
        final exercises = await workoutRepo.watchExercises().first;
        await workoutRepo.toggleSetLog(
          dateKey: dateKey,
          exerciseId: exercises.first.id,
          setNumber: 1,
          defaultReps: 8,
        );
        final history =
            await workoutRepo.watchExerciseHistory(exercises.first.id).first;
        expect(history.length, 1);
        expect(history.first.repsCompleted, 8);
      } finally {
        await db.close();
      }
    });
  });

  group('Interactive Tracked Details', () {
    testWidgets(
        'tapping past weigh-in shows BMI at that time, comparisons, and day details; Today cards show tracked details',
        (tester) async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      final fakeNotifs = FakeNotificationService();
      final weightRepo = DriftWeightRepository(db);
      final mealRepo = DriftMealRepository(db);
      final hydrationRepo = DriftHydrationRepository(db);

      try {
        await tester.runAsync(() async {
          await weightRepo.completeOnboarding(
            const OnboardingInput(
              heightCm: 180,
              weightKg: 60.0,
              goal: UserGoal.weightGain,
              dailyCalorieTarget: 2600,
              dailyWaterGoalMl: 2500,
              mealsPerDay: 4,
              firstMealHour: 8,
              firstMealMinute: 0,
              workoutEnabled: false,
              mealRemindersEnabled: true,
              waterRemindersEnabled: false,
            ),
            todayDateKey: '2026-12-04',
          );

          // Move initial starting weigh-in back to Nov 28 so Dec 1 & Dec 4 are newest
          final seededWeights = await weightRepo.watchWeightEntries().first;
          await weightRepo.updateWeightEntry(
            id: seededWeights.first.id,
            weightKg: 60.0,
            recordedAt: DateTime(2026, 11, 28, 8, 0),
            note: 'Starting weigh-in',
          );

          // Log tracked data on a past day (Dec 1) + two follow-up weigh-ins
          await mealRepo.ensureDailyLogsForDate('2026-12-01');
          final dec1Meals = await mealRepo.getDailyLogs('2026-12-01');
          await mealRepo.toggleMealCompleted(dec1Meals.first.id, true);
          await hydrationRepo.addIntake(dateKey: '2026-12-01', amountMl: 500);

          await weightRepo.addWeightEntry(
            weightKg: 62.0,
            recordedAt: DateTime(2026, 12, 1, 8, 15),
            note: 'Dec 1 weigh-in',
          );
          await weightRepo.addWeightEntry(
            weightKg: 64.8,
            recordedAt: DateTime(2026, 12, 4, 8, 15),
            note: 'Dec 4 weigh-in',
          );
        });

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appDatabaseProvider.overrideWithValue(db),
              notificationServiceProvider.overrideWithValue(fakeNotifs),
              nowTickerProvider.overrideWith(
                (ref) => Stream.value(DateTime(2026, 12, 4, 9, 30)),
              ),
            ],
            child: const MealTimeApp(),
          ),
        );
        await tester.pumpAndSettle();

        // Today: tap Calorie Ring Card -> calorie breakdown sheet
        await tester.tap(find.text('Daily Calories'));
        await tester.pumpAndSettle();
        expect(find.text('Today\'s Calorie Breakdown'), findsOneWidget);
        Navigator.of(tester.element(find.text('Today\'s Calorie Breakdown')))
            .pop();
        await tester.pumpAndSettle();

        // Today: log water and tap Hydration header -> hydration details sheet
        await tester.tap(find.text('+250 ml'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Hydration'));
        await tester.pumpAndSettle();
        expect(find.text('Today\'s Hydration'), findsOneWidget);
        expect(find.text('LOGGED DRINKS TODAY (1)'), findsOneWidget);
        Navigator.of(tester.element(find.text('Today\'s Hydration'))).pop();
        await tester.pumpAndSettle();

        // Today: tap meal card body -> meal tracked details sheet
        await tester.tap(find.text('Breakfast'));
        await tester.pumpAndSettle();
        expect(find.text('Pre-Meal Water Hold'), findsOneWidget);
        expect(find.text('Mark Completed'), findsOneWidget);
        Navigator.of(tester.element(find.text('Pre-Meal Water Hold'))).pop();
        await tester.pumpAndSettle();

        // Switch to Progress tab
        await tester.tap(find.text('Progress'));
        await tester.pumpAndSettle();

        // Tap BMI stat tile -> Body Metrics & BMI sheet
        await tester.tap(find.text('BMI'));
        await tester.pumpAndSettle();
        expect(find.text('Body Metrics & BMI'), findsOneWidget);
        Navigator.of(tester.element(find.text('Body Metrics & BMI'))).pop();
        await tester.pumpAndSettle();

        // Past weigh-in (62.0 kg on Dec 1) shows BMI 19.1 (62 / 1.8^2 = 19.14)
        expect(find.text('62.0 kg'), findsOneWidget);
        expect(find.text('BMI 19.1'), findsOneWidget);

        // Tap past weigh-in -> Weigh-In Details with BMI at that time & day snapshot
        await tester.ensureVisible(find.text('62.0 kg'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('62.0 kg'));
        await tester.pumpAndSettle();

        expect(find.text('Weigh-In Details'), findsOneWidget);
        expect(find.text('BMI At That Time'), findsOneWidget);
        expect(find.text('19.1'), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(BottomSheet),
            matching: find.text('Dec 1 weigh-in'),
          ),
          findsOneWidget,
        );
        expect(find.text('-2.8 kg vs latest'), findsOneWidget);
        expect(find.text('500 / 2,500 ml'), findsOneWidget);

        // Open Full Day Breakdown from the weigh-in detail sheet
        await tester.ensureVisible(find.text('Full Day Breakdown'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Full Day Breakdown'));
        await tester.pumpAndSettle();
        expect(find.text('Day Tracked Details'), findsOneWidget);
        expect(find.text('WEIGHT & BMI AT THAT TIME'), findsOneWidget);

        // Close day breakdown sheet, then tap day '1' in ConsistencyCard
        Navigator.of(tester.element(find.text('Day Tracked Details'))).pop();
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('7-Day Consistency'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('1').last);
        await tester.pumpAndSettle();
        expect(find.text('Day Tracked Details'), findsOneWidget);
        Navigator.of(tester.element(find.text('Day Tracked Details'))).pop();
        await tester.pumpAndSettle();

        // Switch to Routine tab and tap a meal template for tracked details
        await tester.tap(find.text('Routine'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Breakfast').last);
        await tester.pumpAndSettle();
        expect(find.text('Edit Meal Template'), findsOneWidget);
        expect(find.text('RECENT TRACKED DAYS'), findsOneWidget);
        Navigator.of(tester.element(find.text('Edit Meal Template'))).pop();
        await tester.pumpAndSettle();
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
        await tester.runAsync(() => db.close());
      }
    });
  });

  group('Onboarding -> Main App Flow', () {
    testWidgets(
        'launches into 3-step onboarding with no hardcoded user defaults and builds personalized tabs',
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
                (ref) => Stream.value(DateTime(2026, 12, 4, 9, 30)),
              ),
            ],
            child: const MealTimeApp(),
          ),
        );

        await tester.pumpAndSettle();

        // Step 1: Onboarding starts clean and asks user measurements
        expect(find.text('Step 1 of 3'), findsOneWidget);
        expect(find.text('Tailor Meal Time to you'), findsOneWidget);

        await tester.enterText(
          find.widgetWithText(TextFormField, 'Height (cm)'),
          '178',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Weight (kg)'),
          '68.0',
        );
        await tester.pumpAndSettle();

        expect(find.textContaining('BMI 21.5'), findsOneWidget);

        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();

        // Step 2: Targets & Meal Cadence
        expect(find.text('Step 2 of 3'), findsOneWidget);
        expect(find.text('Set your daily rhythm'), findsOneWidget);
        await tester.ensureVisible(find.text('4'));
        await tester.tap(find.text('4'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();

        // Step 3: Custom workout days + Build My Routine
        expect(find.text('Step 3 of 3'), findsOneWidget);
        expect(find.text('Workout Days'), findsOneWidget);
        await tester.tap(find.text('T / T / S'));
        await tester.pumpAndSettle();
        expect(find.text('Tue · Thu · Sat'), findsWidgets);

        await tester.tap(find.text('Build My Routine'));
        await tester.pumpAndSettle();

        // Now inside Today screen
        expect(find.text('Today'), findsWidgets);
        expect(find.text('Daily Calories'), findsOneWidget);
        expect(find.text('Hydration'), findsOneWidget);
        expect(find.text('Safe window to hydrate'), findsOneWidget);

        final savedProfile =
            await (db.select(db.userProfiles)).getSingle();
        expect(savedProfile.workoutDays, '2,4,6');

        final createdMeals = await db.select(db.mealTemplates).get();
        expect(createdMeals.length, 4);

        // Log +250 ml water
        await tester.tap(find.text('+250 ml'));
        await tester.pumpAndSettle();
        expect(find.text('250'), findsOneWidget);

        // Switch to Routine -> Workout tab
        await tester.tap(find.text('Routine'));
        await tester.pumpAndSettle();
        expect(find.text('Default Meal Schedule'), findsOneWidget);

        await tester.tap(find.text('Workout'));
        await tester.pumpAndSettle();
        expect(find.text('Incline Chair Pushups'), findsOneWidget);

        // Switch to Progress tab and verify user's entered measurements
        await tester.tap(find.text('Progress'));
        await tester.pumpAndSettle();
        expect(find.text('Baseline & BMI'), findsOneWidget);
        expect(find.text('68.0 kg'), findsWidgets);
        expect(find.text('178 cm'), findsOneWidget);
        expect(find.text('21.5'), findsOneWidget);
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
        await db.close();
      }
    });
  });
}
