import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:meal_time/core/domain/models/progress_models.dart';
import 'package:meal_time/core/theme/app_colors.dart';
import 'package:meal_time/core/widgets/app_card.dart';
import 'package:meal_time/core/widgets/status_pill.dart';

/// Clean 7-day completion dot strip and personal consistency streak card.
class ConsistencyCard extends StatelessWidget {
  const ConsistencyCard({
    super.key,
    required this.summary,
    this.onSelectDay,
    this.onOpenCalendar,
  });

  final ConsistencySummary summary;
  final ValueChanged<DayConsistency>? onSelectDay;
  final VoidCallback? onOpenCalendar;

  static final DateFormat _dayInitialFormat = DateFormat('E');

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;
    final streak = summary.currentStreak;

    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '7-Day Consistency',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      onSelectDay != null
                          ? '4+ meals or 75% · tap a day for details'
                          : '4+ meals or 75% plan completed',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: semantic.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (onOpenCalendar != null) ...[
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: 'Browse past days',
                  onPressed: onOpenCalendar,
                  icon: Icon(
                    Icons.calendar_month_outlined,
                    size: 19,
                    color: semantic.textSecondary,
                  ),
                ),
                const SizedBox(width: 2),
              ],
              InkWell(
                borderRadius: BorderRadius.circular(999),
                onTap: onOpenCalendar,
                child: StatusPill(
                  label: '$streak ${streak == 1 ? 'day' : 'days'} streak',
                  tone: streak > 0
                      ? StatusPillTone.emerald
                      : StatusPillTone.neutral,
                  icon: Icons.bolt_rounded,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: summary.lastSevenDays.asMap().entries.map((entry) {
              final isToday = entry.key == summary.lastSevenDays.length - 1;
              final day = entry.value;
              final dayLabel = _dayInitialFormat.format(day.date).substring(0, 1);

              return InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: onSelectDay == null ? null : () => onSelectDay!(day),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 4,
                  ),
                  child: Column(
                    children: [
                      Text(
                        dayLabel,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: isToday
                              ? theme.colorScheme.primary
                              : semantic.textSecondary,
                          fontWeight:
                              isToday ? FontWeight.w700 : FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 8),
                      _ConsistencyDot(level: day.level, isToday: isToday),
                      const SizedBox(height: 6),
                      Text(
                        '${day.date.day}',
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontSize: 10,
                          color: isToday
                              ? theme.colorScheme.onSurface
                              : semantic.textSecondary,
                          fontWeight:
                              isToday ? FontWeight.w700 : FontWeight.w500,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class _ConsistencyDot extends StatelessWidget {
  const _ConsistencyDot({required this.level, required this.isToday});

  final ConsistencyLevel level;
  final bool isToday;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;

    final Color fill;
    final Color border;
    Widget? child;

    switch (level) {
      case ConsistencyLevel.complete:
        fill = theme.colorScheme.primary;
        border = theme.colorScheme.primary;
        child = Icon(
          Icons.check_rounded,
          size: 16,
          color: theme.colorScheme.onPrimary,
        );
      case ConsistencyLevel.partial:
        fill = semantic.completedSurface;
        border = semantic.completedBorder;
        child = Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: theme.colorScheme.primary,
            shape: BoxShape.circle,
          ),
        );
      case ConsistencyLevel.empty:
        fill = semantic.subtleFill;
        border = isToday
            ? theme.colorScheme.primary.withValues(alpha: 0.45)
            : semantic.border;
        child = null;
    }

    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        color: fill,
        shape: BoxShape.circle,
        border: Border.all(color: border, width: isToday ? 1.5 : 1),
      ),
      child: Center(child: child),
    );
  }
}
