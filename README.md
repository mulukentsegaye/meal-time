# Meal Time

A local-first, offline-capable Flutter mobile application (Android & iOS) for personalized meal scheduling, pre-meal hydration window management, home strength workouts, and calm personal progress tracking.

---

## Overview & Design Philosophy

Meal Time is designed as a general-purpose, product-ready nutrition and habit companion with a calm, low-cognitive-load interface:

- **Personalized From Launch:** Rather than forcing hardcoded personal defaults, a clean **3-step onboarding flow** asks for the user's height, weight, primary goal, daily calorie & water targets, meal cadence (`3–6 meals/day`), first meal time, and workout/reminder preferences, then generates a tailored daily plan on-device.
- **Minimalist Surfaces:** Soft silver-white light theme (`#F3F4F6` background, `#FFFFFF` cards with `1px` `#E5E7EB` borders and `16px` radius) and an optional deep-slate dark theme (`#0F172A` / `#1E293B` with `#334155` borders) toggleable in Settings.
- **Emerald & Amber Semantic Signals:** Emerald (`#059669` light / `#10B981` dark) marks completed meals, workout sets, and safe hydration windows; soft amber (`#FFFBEB`) warns when a meal is within 30 minutes.
- **Crisp Typography:** `Plus Jakarta Sans` (`google_fonts`) paired with tabular numerals (`FontFeature.tabularFigures()`) for calories, timers, hydration volumes, and body weight.
- **3-Tab Navigation:** Material 3 `NavigationBar` divided into **Today**, **Routine**, and **Progress**, with **Settings** accessible from the top bar.

---

## Core Features

### 1. Guided 3-Step Onboarding (`OnboardingScreen`)
1. **Measurements & Focus:** Captures height (`cm`), weight (`kg`) with live BMI feedback, and primary focus (`Steady Weight Gain`, `Build Muscle & Strength`, `Consistent Daily Routine`, or `Custom Focus`).
2. **Targets & Meal Cadence:** Computes tailored calorie and hydration suggestions from the user's stats (with quick presets + custom input), lets them pick `3–6` or a `Custom (1–8)` meal count, and sets their first meal time.
3. **Training & Alerts:** Lets users opt into the home workout routine with preset (`M/W/F`, `T/T/S`, `Daily`) or custom weekday pills (`M T W T F S S`), or choose a meals-and-hydration-only setup, configure meal/water alerts, and preview their plan before building it.

### 2. Daily Meal Timeline & Calorie Ring (`Today`)
- **Personalized Daily Schedule:** Generates daily meal logs from the user's saved meal templates, summing to their chosen daily calorie target.
- **Instant Check-Offs:** Tapping a meal card marks it completed with subtle haptic feedback and updates the animated daily calorie progress ring.
- **Flexible Editing:** Editing or adding a meal offers **"Save for Today Only"** or **"Update Default for Every Day"**, plus time, calories, food description, reminder toggle, and soft deletion.

### 3. Smart Water-Window Tracker
- **Live 30-Minute Pre-Meal Buffer:** Evaluates the next uncompleted meal on today's timeline every 15 seconds (and immediately on meal check-off):
  - Within **30 minutes before** the next meal: shows an amber pill `"Hold water — meal in X min"`.
  - Otherwise: shows an emerald pill `"Safe window to hydrate"`.
- **Quick Logging & Safe Windows:** Log intake via `+250 ml`, `+500 ml`, undo mistakes, or expand the personalized hydration windows automatically spaced between meals against the user's daily hydration goal.

### 4. Offline Local Reminders (`NotificationService`)
- Uses `flutter_local_notifications`, `timezone`, and `flutter_timezone` for timezone-aware daily repeating alerts with no backend dependency.
- Automatically schedules and reschedules affected notification IDs whenever meal times, reminder toggles, additions, deletions, or water-window preferences change.
- Includes a first-run Android 13+ (`POST_NOTIFICATIONS`) and exact-alarm (`SCHEDULE_EXACT_ALARM`) permission onboarding banner, plus **Send Test Notification** in Settings.

### 5. Customizable Home Workout
- Surfaces a quick-start workout card on **Today** on the user's scheduled training days when enabled, alongside the full editable routine under **Routine → Workout**.
- Pre-populated optional beginner routine (`Incline Chair Pushups`, `Knee Pushups`, `Chair-Tap Squats`, `Floor Glute Bridges`, `Chair Tricep Dips`, `Loaded Backpack Bicep Curls`) with per-set completion chips, exact rep logging, editable exercises, and a floating **60s / 90s Rest Timer** pill.

### 6. Progress, 30-Day Calorie Phases & Consistency (`Progress`)
- **Baseline & Live BMI:** Displays current weight, delta from starting weight, height, and live BMI (`Edit Stats` anytime).
- **Weekly Weigh-In Chart:** Log dated weigh-ins plotted on an interactive `fl_chart` line graph.
- **30-Day Calorie Phase Selector:** Switch between progressive phases anchored to the user's target (`Week 1` 80% → `Week 2` 90% → `Week 3` 96% → `Week 4` 100%) or set a `Custom` kcal target.
- **Consistency Strip & Streak:** 7-day completion dot strip and personal consistency streak (≥75% of the day's meal plan completed).

---

## Architecture & Local-First Sync Readiness

The codebase follows a **Clean Feature-First** layout with an abstracted repository layer backed by Drift SQLite:

```text
lib/
├── main.dart
├── core/
│   ├── data/repositories/       # Drift implementations (DriftMealRepository, etc.)
│   ├── database/
│   │   ├── app_database.dart    # Drift database & schema v2 migrations
│   │   ├── app_database.g.dart  # Generated Drift code
│   │   └── tables/              # SyncColumnsMixin + feature Drift tables
│   ├── domain/
│   │   ├── models/              # Immutable domain entities & OnboardingInput
│   │   ├── repositories/        # Abstract Meal, Hydration, Workout & Weight repositories
│   │   └── services/            # RoutinePlanBuilder (personalized schedule generator)
│   ├── providers/               # Riverpod 3 providers, live clock, rest timer & coordinator
│   ├── services/                # NotificationService & LocalNotificationService
│   ├── theme/                   # Material 3 light/dark themes & semantic extensions
│   ├── utils/                   # Date/time formatting, workout day & BMI helpers
│   └── widgets/                 # Shared AppCard, StatusPill, and RestTimerPill
└── features/
    ├── onboarding/              # OnboardingScreen (3-step personalized setup)
    ├── today/                   # TodayScreen, CalorieRingCard, HydrationBanner, MealEditorSheet
    ├── plan/                    # RoutineScreen (Meal templates & hydration window settings)
    ├── workout/                 # WorkoutPlanView, WorkoutSessionScreen, ExerciseEditorSheet
    ├── progress/                # ProgressScreen, WeightChartCard, CaloriePhaseCard, ConsistencyCard
    └── settings/                # SettingsScreen (Theme, alerts, water goal, workout toggle, redo setup)
```

### Sync-Ready Database Columns
Every Drift table mixes in `SyncColumnsMixin` (`lib/core/database/tables/sync_columns.dart`):
- `id` (`TEXT`, Primary Key, UUID v4)
- `createdAt` (`DateTime`)
- `updatedAt` (`DateTime`)
- `isDeleted` (`Bool`, default `false` — soft deletes preserve tombstones for sync)
- `isSynced` (`Bool`, default `false` — flagged on every local create/update/soft-delete)

All UI widgets and Riverpod providers interact exclusively with the four abstract interfaces (`MealRepository`, `HydrationRepository`, `WorkoutRepository`, `WeightRepository`), enabling a future cloud sync adapter (e.g., Supabase or REST) without touching presentation code.

---

## Tech Stack

| Layer | Packages |
| :--- | :--- |
| **Framework** | Flutter (Material 3, Dart `^3.13.0`) |
| **State Management** | `flutter_riverpod` (`^3.5.0`) |
| **Local Database** | `drift` (`^2.35.4`), `drift_flutter`, `sqlite3_flutter_libs`, `path_provider` |
| **Local Notifications** | `flutter_local_notifications` (`^23.0.4`), `timezone`, `flutter_timezone` |
| **Charts & UI** | `fl_chart` (`^1.3.2`), `google_fonts` (`^9.0.0`), `intl`, `uuid` |
| **Codegen** | `drift_dev`, `build_runner` |

---

## Getting Started

### Prerequisites
- Flutter SDK `3.44.0` or newer (developed and verified with **Flutter 3.47.0 / Dart 3.13.0**)
- Android SDK (`compileSdk = 37`, Java 17, core library desugaring enabled in `android/app/build.gradle.kts`) and/or Xcode for iOS

### Setup & Run

```bash
# 1. Install dependencies
flutter pub get

# 2. Generate Drift database bindings (if modifying database tables)
dart run build_runner build --delete-conflicting-outputs

# 3. Run static analysis
flutter analyze --no-pub

# 4. Run unit & widget integration tests
flutter test --no-pub

# 5. Launch on a connected device or emulator
flutter run
```

### Platform Notification Configuration
- **Android:** `android/app/src/main/AndroidManifest.xml` declares `POST_NOTIFICATIONS`, `RECEIVE_BOOT_COMPLETED`, `SCHEDULE_EXACT_ALARM`, `VIBRATE`, and the `flutter_local_notifications` scheduled/boot receivers; `android/app/build.gradle.kts` enables `isCoreLibraryDesugaringEnabled = true` with `desugar_jdk_libs:2.1.4`, and `android/app/src/main/res/raw/keep.xml` retains notification icons under R8.
- **iOS:** `ios/Runner/AppDelegate.swift` sets `UNUserNotificationCenter.current().delegate` and registers the `FlutterLocalNotificationsPlugin` registrant callback for `UIScene` lifecycle support.

---

## Testing

The test suite in `test/widget_test.dart` runs against an isolated in-memory Drift SQLite database (`NativeDatabase.memory()`) and a `FakeNotificationService`, covering:
- BMI computation and 30-minute pre-meal water buffer transitions
- `RoutinePlanBuilder` personalized calorie, meal timing, and safe hydration window generation
- `"Save for Today Only"` vs. `"Update Default for Every Day"` persistence and soft-delete metadata (`isDeleted`, `isSynced`)
- Fresh-launch 3-step onboarding flow generating the personalized **Today**, **Routine**, and **Progress** screens
