import 'package:meal_time/core/domain/models/progress_models.dart';

/// Abstract contract for weight logs, user onboarding/profile stats,
/// 30-day calorie phases, consistency tracking, and app preferences.
abstract class WeightRepository {
  Stream<UserProfileModel?> watchProfile();

  Future<UserProfileModel?> getProfile();

  Future<UserProfileModel> completeOnboarding(
    OnboardingInput input, {
    required String todayDateKey,
  });

  Future<void> reopenOnboarding();

  Future<void> updateProfileStats({
    required double heightCm,
    required double startingWeightKg,
  });

  Future<void> updateWaterGoal(int dailyWaterGoalMl);

  Future<void> setWorkoutEnabled(bool enabled);

  Future<void> updateWorkoutDays(List<int> workoutDays);

  Future<void> updateCaloriePhase({
    required CaloriePhase phase,
    int? customCalories,
  });

  Future<void> setDarkMode(bool isDarkMode);

  Future<void> setWaterRemindersEnabled(bool enabled);

  Future<void> setPermissionBannerDismissed(bool dismissed);

  Stream<List<WeightEntryModel>> watchWeightEntries();

  Future<void> addWeightEntry({
    required double weightKg,
    required DateTime recordedAt,
    String? note,
  });

  Future<void> updateWeightEntry({
    required String id,
    required double weightKg,
    required DateTime recordedAt,
    String? note,
  });

  Future<void> softDeleteWeightEntry(String entryId);

  Stream<ConsistencySummary> watchConsistencySummary(DateTime anchorDate);
}
