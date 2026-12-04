import 'package:flutter/material.dart';

/// Design tokens for the minimalist, calm light and dark themes.
abstract final class AppColors {
  // Light palette
  static const Color lightBackground = Color(0xFFF3F4F6);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightBorder = Color(0xFFE5E7EB);
  static const Color lightPrimary = Color(0xFF059669);
  static const Color lightPrimarySoft = Color(0xFFECFDF5);
  static const Color lightPrimarySoftBorder = Color(0xFFA7F3D0);
  static const Color lightTextPrimary = Color(0xFF111827);
  static const Color lightTextSecondary = Color(0xFF6B7280);
  static const Color lightAmberSoft = Color(0xFFFFFBEB);
  static const Color lightAmberBorder = Color(0xFFFDE68A);
  static const Color lightAmberText = Color(0xFFB45309);
  static const Color lightSubtleFill = Color(0xFFF9FAFB);

  // Dark palette
  static const Color darkBackground = Color(0xFF0F172A);
  static const Color darkSurface = Color(0xFF1E293B);
  static const Color darkBorder = Color(0xFF334155);
  static const Color darkPrimary = Color(0xFF10B981);
  static const Color darkPrimarySoft = Color(0xFF0D2F27);
  static const Color darkPrimarySoftBorder = Color(0xFF065F46);
  static const Color darkTextPrimary = Color(0xFFF8FAFC);
  static const Color darkTextSecondary = Color(0xFF94A3B8);
  static const Color darkAmberSoft = Color(0xFF2B1F0E);
  static const Color darkAmberBorder = Color(0xFF92400E);
  static const Color darkAmberText = Color(0xFFFBBF24);
  static const Color darkSubtleFill = Color(0xFF162032);
}

/// Theme extension carrying semantic surface, border, and buffer status colors.
@immutable
class AppSemanticColors extends ThemeExtension<AppSemanticColors> {
  const AppSemanticColors({
    required this.border,
    required this.subtleFill,
    required this.completedSurface,
    required this.completedBorder,
    required this.completedForeground,
    required this.warningSurface,
    required this.warningBorder,
    required this.warningForeground,
    required this.textSecondary,
  });

  final Color border;
  final Color subtleFill;
  final Color completedSurface;
  final Color completedBorder;
  final Color completedForeground;
  final Color warningSurface;
  final Color warningBorder;
  final Color warningForeground;
  final Color textSecondary;

  static const light = AppSemanticColors(
    border: AppColors.lightBorder,
    subtleFill: AppColors.lightSubtleFill,
    completedSurface: AppColors.lightPrimarySoft,
    completedBorder: AppColors.lightPrimarySoftBorder,
    completedForeground: AppColors.lightPrimary,
    warningSurface: AppColors.lightAmberSoft,
    warningBorder: AppColors.lightAmberBorder,
    warningForeground: AppColors.lightAmberText,
    textSecondary: AppColors.lightTextSecondary,
  );

  static const dark = AppSemanticColors(
    border: AppColors.darkBorder,
    subtleFill: AppColors.darkSubtleFill,
    completedSurface: AppColors.darkPrimarySoft,
    completedBorder: AppColors.darkPrimarySoftBorder,
    completedForeground: AppColors.darkPrimary,
    warningSurface: AppColors.darkAmberSoft,
    warningBorder: AppColors.darkAmberBorder,
    warningForeground: AppColors.darkAmberText,
    textSecondary: AppColors.darkTextSecondary,
  );

  @override
  AppSemanticColors copyWith({
    Color? border,
    Color? subtleFill,
    Color? completedSurface,
    Color? completedBorder,
    Color? completedForeground,
    Color? warningSurface,
    Color? warningBorder,
    Color? warningForeground,
    Color? textSecondary,
  }) {
    return AppSemanticColors(
      border: border ?? this.border,
      subtleFill: subtleFill ?? this.subtleFill,
      completedSurface: completedSurface ?? this.completedSurface,
      completedBorder: completedBorder ?? this.completedBorder,
      completedForeground: completedForeground ?? this.completedForeground,
      warningSurface: warningSurface ?? this.warningSurface,
      warningBorder: warningBorder ?? this.warningBorder,
      warningForeground: warningForeground ?? this.warningForeground,
      textSecondary: textSecondary ?? this.textSecondary,
    );
  }

  @override
  AppSemanticColors lerp(covariant AppSemanticColors? other, double t) {
    if (other is! AppSemanticColors) return this;
    return AppSemanticColors(
      border: Color.lerp(border, other.border, t)!,
      subtleFill: Color.lerp(subtleFill, other.subtleFill, t)!,
      completedSurface:
          Color.lerp(completedSurface, other.completedSurface, t)!,
      completedBorder: Color.lerp(completedBorder, other.completedBorder, t)!,
      completedForeground:
          Color.lerp(completedForeground, other.completedForeground, t)!,
      warningSurface: Color.lerp(warningSurface, other.warningSurface, t)!,
      warningBorder: Color.lerp(warningBorder, other.warningBorder, t)!,
      warningForeground:
          Color.lerp(warningForeground, other.warningForeground, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
    );
  }
}

extension AppThemeBuildContextX on BuildContext {
  AppSemanticColors get semanticColors =>
      Theme.of(this).extension<AppSemanticColors>() ?? AppSemanticColors.light;
}
