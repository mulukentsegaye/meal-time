# Meal Time

A local-first, offline-capable Flutter mobile application (Android & iOS) for structured weight-gain meal scheduling, pre-meal hydration window management, beginner home strength workouts, and calm personal progress tracking.

---

## Overview & Design Philosophy

Meal Time is built around a calm, low-cognitive-load interface designed for daily consistency:

- **Minimalist Surfaces:** Soft silver-white light theme (`#F3F4F6` background, `#FFFFFF` cards with `1px` `#E5E7EB` borders and `16px` radius) and an optional deep-slate dark theme (`#0F172A` / `#1E293B` with `#334155` borders) toggleable in Settings.
- **Emerald & Amber Semantic Signals:** Emerald (`#059669` light / `#10B981` dark) marks completed meals, workout sets, and safe hydration windows; soft amber (`#FFFBEB`) warns when a meal is within 30 minutes.
- **Crisp Typography:** `Plus Jakarta Sans` (`google_fonts`) paired with tabular numerals (`FontFeature.tabularFigures()`) for calorie targets, timers, hydration volumes, and body weight.
- **3-Tab Navigation:** Clean Material 3 `NavigationBar` divided into **Today**, **Routine**, and **Progress**, with **Settings** accessible from the top bar.

---

## Core Features

### 1. Daily Meal Timeline & Calorie Ring (`Today`)
- **First-Launch Seeded Routine (~2,900 kcal):** Automatically seeds 6 structured daily meals and generates each day's timeline from active templates:

| Time | Meal | Target Calories | Default Description |
| :--- | :--- | :---: | :--- |
| 08:00 AM | Breakfast (Cafe + Dorm) | ~650 kcal | Bread with firfir + 1 banana + 1 slice bread & 2 tbsp peanut butter |
| 10:30 AM | Morning Snack | ~350 kcal | 2 boiled/fried eggs + 1 slice bread (or potato sandwich) |
| 01:00 PM | Lunch (Cafe) | ~550 kcal | Injera with shiro, misir, or ater (prioritize thick wot) |
| 04:00 PM | Afternoon Snack | ~500 kcal | 2 slices bread + 2 tbsp peanut butter + 1 banana |
| 07:00 PM | Dinner | ~550 kcal | Cafe injera with wot (or rice/potatoes + 2 eggs) |
| 09:30 PM | Pre-Sleep Snack | ~300 kcal | 1 slice bread + 1.5 tbsp peanut butter + 1 boiled egg (30–45 min before bed) |

- **Instant Check-Offs:** Tapping any meal card marks it completed with subtle haptic feedback and animates the top daily calorie progress ring.
- **Flexible Editing:** Editing or adding a meal lets you choose **"Save for Today Only"** or **"Update Default for Every Day"**, adjust title, time, calories, food description, and reminder toggle, or remove meals cleanly.

### 2. Smart Water-Window Tracker (3,300 ml Daily Goal)
- **Live 30-Minute Pre-Meal Buffer:** Evaluates the next uncompleted meal on today's timeline every 15 seconds (and immediately upon meal check-off):
  - Within **30 minutes before** the next meal: displays an amber pill `"Hold water — meal in X min"`.
  - Otherwise: displays an emerald pill `"Safe window to hydrate"`.
- **Quick Logging & Expandable Windows:** Log water in one tap via `+250 ml`, `+500 ml`, undo mistakes, or expand the 6 seeded hydration windows:
  - `07:00 AM` (`500 ml`) · `09:00–10:00 AM` (`600 ml`) · `11:30 AM–12:30 PM` (`600 ml`)
  - `02:00–03:30 PM` (`800 ml`) · `05:00–06:30 PM` (`500 ml`) · `08:00–09:00 PM` (`300 ml`)

### 3. Offline Local Reminders (`NotificationService`)
- Uses `flutter_local_notifications`, `timezone`, and `flutter_timezone` for timezone-aware daily repeating alerts without any server dependency.
- Automatically schedules and reschedules affected notification IDs whenever meal times, reminder toggles, additions, deletions, or water-window preferences change.
- Includes a first-run Android 13+ (`POST_NOTIFICATIONS`) and exact-alarm (`SCHEDULE_EXACT_ALARM`) permission onboarding banner, plus a **Send Test Notification** button in Settings.

### 4. Beginner Home Workout (Mon / Wed / Fri)
- Surfaces a quick-start workout card on the **Today** tab on Mondays, Wednesdays, and Fridays, alongside the full editable plan under **Routine → Workout (M/W/F)**.
- Pre-populated bodyweight + backpack routine:
  - **Incline Chair Pushups:** 3 sets × 6–8 reps
  - **Knee Pushups:** 2 sets × 5–8 reps
  - **Chair-Tap Squats:** 3 sets × 10–12 reps
  - **Floor Glute Bridges:** 3 sets × 12 reps
  - **Chair Tricep Dips:** 2 sets × 6–8 reps
  - **Loaded Backpack Bicep Curls:** 3 sets × 10 reps/arm
- Supports checking off individual sets, logging exact reps per set, adding/editing/removing exercises, and triggering a floating **60s / 90s Rest Timer** pill.

### 5. Progress, 30-Day Calorie Phases & Consistency (`Progress`)
- **Baseline & Live BMI:** Pre-populated with `185 cm` height and `53.0 kg` starting weight (editable), computing live BMI (`15.5` at baseline) and delta from starting weight.
- **Weekly Weigh-In Chart:** Log dated weigh-ins (with optional notes) plotted on an interactive `fl_chart` line graph.
- **30-Day Calorie Phase Selector:** Switch seamlessly between `Week 1 (2,300 kcal)`, `Week 2 (2,650 kcal)`, `Week 3 (2,850 kcal)`, `Week 4 (2,900 kcal)`, or a **Custom** target.
- **Consistency Strip & Streak:** 7-day completion dot strip and personal consistency streak (4+ meals or ≥75% of the day's meal plan completed).

---

## Architecture & Local-First Sync Readiness

The codebase follows a **Clean Feature-First** layout with an abstracted repository layer backed by Drift SQLite:

```text
lib/
├── main.dart
├── core/
│   ├── data/repositories/       # Drift implementations (DriftMealRepository, etc.)
│   ├── database/
│   │   ├── app_database.dart    # Drift database & migration lifecycle
│   │   ├── app_database.g.dart  # Generated Drift code
│   │   ├── seed_data.dart       # First-launch seeders & default reset definitions
│   │   └── tables/              # SyncColumnsMixin + feature Drift tables
│   ├── domain/
│   │   ├── models/              # Immutable domain entities
│   │   └── repositories/        # Abstract Meal, Hydration, Workout & Weight repositories
│   ├── providers/               # Riverpod 3 providers, live clock, rest timer & coordinator
│   ├── services/                # NotificationService & LocalNotificationService
│   ├── theme/                   # Material 3 light/dark themes & semantic extensions
│   ├── utils/                   # Date/time formatting, workout day & BMI helpers
│   └── widgets/                 # Shared AppCard, StatusPill, and RestTimerPill
└── features/
    ├── today/                   # TodayScreen, CalorieRingCard, HydrationBanner, MealEditorSheet
    ├── plan/                    # RoutineScreen (Meal templates & hydration window settings)
    ├── workout/                 # WorkoutPlanView, WorkoutSessionScreen, ExerciseEditorSheet
    ├── progress/                # ProgressScreen, WeightChartCard, CaloriePhaseCard, ConsistencyCard
    └── settings/                # SettingsScreen (Theme, permissions, test alert, reset defaults)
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
- `"Save for Today Only"` vs. `"Update Default for Every Day"` persistence and soft-delete metadata (`isDeleted`, `isSynced`)
- First-launch seeding totals (6 meals / 2,900 kcal, 6 water windows / 3,300 ml, 6 workout exercises) and 3-tab navigation flow
