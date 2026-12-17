import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:meal_time/core/domain/models/meal_models.dart';
import 'package:meal_time/core/theme/app_colors.dart';
import 'package:meal_time/core/utils/time_utils.dart';
import 'package:meal_time/core/widgets/app_card.dart';

/// Clean timeline meal card: tap the check button to toggle completion;
/// tap the card body to view tracked meal details, or tap Edit to modify.
class MealTimelineCard extends StatelessWidget {
  const MealTimelineCard({
    super.key,
    required this.meal,
    required this.onToggleComplete,
    required this.onEdit,
    this.onOpenDetails,
  });

  final DailyMealLogModel meal;
  final VoidCallback onToggleComplete;
  final VoidCallback onEdit;
  final VoidCallback? onOpenDetails;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;
    final completed = meal.isCompleted;

    return AppCard(
      onTap: onOpenDetails ??
          () {
            HapticFeedback.lightImpact();
            onToggleComplete();
          },
      backgroundColor:
          completed ? semantic.completedSurface : theme.colorScheme.surface,
      borderColor: completed ? semantic.completedBorder : semantic.border,
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(999),
            onTap: () {
              HapticFeedback.lightImpact();
              onToggleComplete();
            },
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: completed
                      ? theme.colorScheme.primary
                      : Colors.transparent,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: completed
                        ? theme.colorScheme.primary
                        : semantic.textSecondary.withValues(alpha: 0.45),
                    width: 1.75,
                  ),
                ),
                child: completed
                    ? Icon(
                        Icons.check_rounded,
                        size: 16,
                        color: theme.colorScheme.onPrimary,
                      )
                    : null,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      TimeUtils.formatTimeOfDay(meal.hour, meal.minute),
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: completed
                            ? semantic.completedForeground
                            : theme.colorScheme.primary,
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '~${meal.calories} kcal',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: semantic.textSecondary,
                        fontWeight: FontWeight.w600,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    if (!meal.reminderEnabled) ...[
                      const SizedBox(width: 6),
                      Icon(
                        Icons.notifications_off_outlined,
                        size: 13,
                        color: semantic.textSecondary,
                      ),
                    ],
                    if (meal.isCustomForDay) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surface,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: semantic.border),
                        ),
                        child: Text(
                          'Today',
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontSize: 10,
                            color: semantic.textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                    const Spacer(),
                    InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: onEdit,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        child: Text(
                          'Edit',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: semantic.textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  meal.title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: completed
                        ? theme.colorScheme.onSurface.withValues(alpha: 0.78)
                        : theme.colorScheme.onSurface,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  meal.description,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: semantic.textSecondary,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
