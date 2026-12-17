import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:meal_time/core/domain/models/progress_models.dart';
import 'package:meal_time/core/theme/app_colors.dart';
import 'package:meal_time/core/widgets/app_card.dart';

/// Top summary card showing completed vs. target daily calories in a minimal ring.
class CalorieRingCard extends StatelessWidget {
  const CalorieRingCard({
    super.key,
    required this.consumedCalories,
    required this.targetCalories,
    required this.completedMeals,
    required this.totalMeals,
    required this.phase,
    this.onTap,
    this.onPhaseTap,
  });

  final int consumedCalories;
  final int targetCalories;
  final int completedMeals;
  final int totalMeals;
  final CaloriePhase phase;
  final VoidCallback? onTap;
  final VoidCallback? onPhaseTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;
    final progress = targetCalories <= 0
        ? 0.0
        : (consumedCalories / targetCalories).clamp(0.0, 1.0);
    final remaining = math.max(0, targetCalories - consumedCalories);
    final percent = (progress * 100).round();

    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(18),
      child: Row(
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: progress),
            duration: const Duration(milliseconds: 450),
            curve: Curves.easeOutCubic,
            builder: (context, animatedValue, _) {
              return SizedBox(
                width: 86,
                height: 86,
                child: CustomPaint(
                  painter: _CalorieRingPainter(
                    progress: animatedValue,
                    trackColor: semantic.border,
                    progressColor: theme.colorScheme.primary,
                  ),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '$percent%',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        Text(
                          'target',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: semantic.textSecondary,
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'Daily Calories',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: semantic.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Spacer(),
                    InkWell(
                      onTap: onPhaseTap,
                      borderRadius: BorderRadius.circular(999),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: semantic.completedSurface,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: semantic.completedBorder),
                        ),
                        child: Text(
                          phase.label,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: semantic.completedForeground,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                RichText(
                  text: TextSpan(
                    children: [
                      TextSpan(
                        text: _formatNumber(consumedCalories),
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      TextSpan(
                        text: ' / ${_formatNumber(targetCalories)} kcal',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: semantic.textSecondary,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  remaining == 0
                      ? 'Target reached · $completedMeals/$totalMeals meals'
                      : '${_formatNumber(remaining)} kcal left · $completedMeals/$totalMeals meals',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: remaining == 0
                        ? semantic.completedForeground
                        : semantic.textSecondary,
                    fontWeight:
                        remaining == 0 ? FontWeight.w600 : FontWeight.w400,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static String _formatNumber(int value) {
    final str = value.toString();
    if (str.length <= 3) return str;
    return '${str.substring(0, str.length - 3)},${str.substring(str.length - 3)}';
  }
}

class _CalorieRingPainter extends CustomPainter {
  _CalorieRingPainter({
    required this.progress,
    required this.trackColor,
    required this.progressColor,
  });

  final double progress;
  final Color trackColor;
  final Color progressColor;

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 8.5;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    final progressPaint = Paint()
      ..color = progressColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, trackPaint);

    if (progress > 0) {
      final sweepAngle = 2 * math.pi * progress.clamp(0.0, 1.0);
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        sweepAngle,
        false,
        progressPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CalorieRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.progressColor != progressColor;
  }
}
