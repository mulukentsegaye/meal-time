import 'package:intl/intl.dart';

/// Date, time, buffer, and biometric calculation utilities.
abstract final class TimeUtils {
  static final DateFormat _dateKeyFormat = DateFormat('yyyy-MM-dd');
  static final DateFormat _shortDateFormat = DateFormat('MMM d');
  static final DateFormat _dateWithYearFormat = DateFormat('MMM d, y');
  static final DateFormat _fullDateFormat = DateFormat('EEE, MMM d, y');
  static final DateFormat _headerDateFormat = DateFormat('EEEE, MMM d');

  /// Returns canonical `yyyy-MM-dd` date key for local calendar day.
  static String toDateKey(DateTime date) => _dateKeyFormat.format(date);

  /// Parses a `yyyy-MM-dd` date key back to local midnight [DateTime].
  static DateTime fromDateKey(String dateKey) {
    final parts = dateKey.split('-');
    return DateTime(
      int.parse(parts[0]),
      int.parse(parts[1]),
      int.parse(parts[2]),
    );
  }

  /// Formats e.g. `Friday, Dec 4`.
  static String formatHeaderDate(DateTime date) =>
      _headerDateFormat.format(date);

  /// Formats e.g. `Dec 4`.
  static String formatShortDate(DateTime date) => _shortDateFormat.format(date);

  /// Formats e.g. `Dec 4, 2026`.
  static String formatDateWithYear(DateTime date) =>
      _dateWithYearFormat.format(date);

  /// Formats e.g. `Fri, Dec 4, 2026`.
  static String formatFullDate(DateTime date) => _fullDateFormat.format(date);

  /// Formats integer counts with thousands commas, e.g. `2,900`.
  static String formatCount(int value) {
    final negative = value < 0;
    final str = value.abs().toString();
    final buf = StringBuffer();
    for (var i = 0; i < str.length; i++) {
      final remaining = str.length - i;
      if (i > 0 && remaining % 3 == 0) {
        buf.write(',');
      }
      buf.write(str[i]);
    }
    return negative ? '-$buf' : buf.toString();
  }

  /// Formats the 30-minute pre-meal water hold range (e.g. `12:30 PM – 01:00 PM`).
  static String formatPreMealBufferWindow(int hour, int minute) {
    final mealMinutes = hour * 60 + minute;
    final holdStart = (mealMinutes - 30).clamp(0, 23 * 60 + 59);
    final startLabel = formatTimeOfDay(holdStart ~/ 60, holdStart % 60);
    final endLabel = formatTimeOfDay(hour, minute);
    return '$startLabel – $endLabel';
  }

  /// Formats hour/minute into clean 12-hour label like `08:00 AM`.
  static String formatTimeOfDay(int hour, int minute) {
    final period = hour >= 12 ? 'PM' : 'AM';
    final displayHour = hour % 12 == 0 ? 12 : hour % 12;
    final hh = displayHour.toString().padLeft(2, '0');
    final mm = minute.toString().padLeft(2, '0');
    return '$hh:$mm $period';
  }

  /// Formats a [DateTime] time like `8:15 AM`.
  static String formatClockTime(DateTime dateTime) =>
      formatTimeOfDay(dateTime.hour, dateTime.minute);

  /// Formats seconds into `MM:SS` for the workout rest timer.
  static String formatDurationMmSs(int totalSeconds) {
    final clamped = totalSeconds < 0 ? 0 : totalSeconds;
    final minutes = (clamped ~/ 60).toString().padLeft(2, '0');
    final seconds = (clamped % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  static const List<int> defaultWorkoutDays = [
    DateTime.monday,
    DateTime.wednesday,
    DateTime.friday,
  ];

  static const Map<int, String> _shortDayNames = {
    DateTime.monday: 'Mon',
    DateTime.tuesday: 'Tue',
    DateTime.wednesday: 'Wed',
    DateTime.thursday: 'Thu',
    DateTime.friday: 'Fri',
    DateTime.saturday: 'Sat',
    DateTime.sunday: 'Sun',
  };

  static const Map<int, String> _dayLetters = {
    DateTime.monday: 'M',
    DateTime.tuesday: 'T',
    DateTime.wednesday: 'W',
    DateTime.thursday: 'T',
    DateTime.friday: 'F',
    DateTime.saturday: 'S',
    DateTime.sunday: 'S',
  };

  static String weekdayShort(int weekday) => _shortDayNames[weekday] ?? '';

  static String weekdayLetter(int weekday) => _dayLetters[weekday] ?? '';

  static List<int> parseWorkoutDays(String raw) {
    final parsed = raw
        .split(',')
        .map((e) => int.tryParse(e.trim()))
        .whereType<int>()
        .where((d) => d >= 1 && d <= 7)
        .toSet()
        .toList()
      ..sort();
    return parsed.isEmpty ? List<int>.from(defaultWorkoutDays) : parsed;
  }

  static String formatWorkoutDaysSummary(List<int> days) {
    if (days.isEmpty) return 'Off';
    final sorted = days.toSet().toList()..sort();
    if (sorted.length == 7) return 'Every day';
    return sorted.map(weekdayShort).join(' · ');
  }

  /// Returns true when [date] falls on one of the user's configured [workoutDays].
  static bool isWorkoutDay(
    DateTime date, {
    List<int> workoutDays = defaultWorkoutDays,
  }) {
    return workoutDays.contains(date.weekday);
  }

  /// Calculates BMI from height in cm and weight in kg.
  static double calculateBmi({
    required double heightCm,
    required double weightKg,
  }) {
    if (heightCm <= 0 || weightKg <= 0) return 0;
    final meters = heightCm / 100.0;
    return weightKg / (meters * meters);
  }

  /// Computes weight in kg corresponding to a target [bmi] and [heightCm].
  static double weightForBmi({
    required double heightCm,
    required double bmi,
  }) {
    if (heightCm <= 0 || bmi <= 0) return 0;
    final meters = heightCm / 100.0;
    return bmi * meters * meters;
  }

  /// Human-friendly calm BMI context label.
  static String bmiCategory(double bmi) {
    if (bmi <= 0) return 'Unset';
    if (bmi < 18.5) return 'Underweight · Gain focus';
    if (bmi < 25.0) return 'Healthy range';
    if (bmi < 30.0) return 'Above baseline';
    return 'Elevated range';
  }
}
