import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:meal_time/core/domain/models/progress_models.dart';
import 'package:meal_time/core/theme/app_colors.dart';
import 'package:meal_time/core/utils/time_utils.dart';
import 'package:meal_time/core/widgets/app_card.dart';

/// Minimalist weight-gain progress chart with interactive tooltips and recent entries.
class WeightChartCard extends StatelessWidget {
  const WeightChartCard({
    super.key,
    required this.entries,
    required this.heightCm,
    required this.onAddWeighIn,
    required this.onSelectEntry,
    required this.onDeleteEntry,
    this.onViewAll,
  });

  final List<WeightEntryModel> entries;
  final double heightCm;
  final VoidCallback onAddWeighIn;
  final ValueChanged<WeightEntryModel> onSelectEntry;
  final ValueChanged<WeightEntryModel> onDeleteEntry;
  final VoidCallback? onViewAll;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;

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
                      'Weekly Weigh-Ins',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      entries.isEmpty
                          ? 'Track steady weekly progression'
                          : '${entries.length} ${entries.length == 1 ? 'entry' : 'entries'} · tap date for BMI & logs',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: semantic.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              FilledButton.tonalIcon(
                style: FilledButton.styleFrom(
                  backgroundColor: semantic.completedSurface,
                  foregroundColor: semantic.completedForeground,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                onPressed: onAddWeighIn,
                icon: const Icon(Icons.add_rounded, size: 17),
                label: const Text('Log Weight'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (entries.isEmpty)
            Container(
              height: 140,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: semantic.subtleFill,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: semantic.border),
              ),
              child: Text(
                'Log your first weigh-in to plot your trend.',
                style: theme.textTheme.bodySmall,
              ),
            )
          else
            SizedBox(
              height: 185,
              child: _buildChart(context, theme, semantic),
            ),
          if (entries.isNotEmpty) ...[
            const SizedBox(height: 14),
            Divider(color: semantic.border),
            const SizedBox(height: 8),
            for (final entry in entries.reversed.take(4))
              InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () => onSelectEntry(entry),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 6,
                  ),
                  child: Row(
                    children: [
                      Text(
                        TimeUtils.formatShortDate(entry.recordedAt),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: semantic.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        '${entry.weightKg.toStringAsFixed(1)} kg',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      if (heightCm > 0) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: semantic.subtleFill,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: semantic.border),
                          ),
                          child: Text(
                            'BMI ${entry.bmiForHeight(heightCm).toStringAsFixed(1)}',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: semantic.textSecondary,
                              fontWeight: FontWeight.w600,
                              fontSize: 10,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                      ],
                      if (entry.note != null) ...[
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            entry.note!,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall,
                          ),
                        ),
                      ] else
                        const Spacer(),
                      if (entries.length > 1)
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                            minWidth: 28,
                            minHeight: 28,
                          ),
                          tooltip: 'Delete entry',
                          onPressed: () => onDeleteEntry(entry),
                          icon: Icon(
                            Icons.close_rounded,
                            size: 16,
                            color: semantic.textSecondary,
                          ),
                        ),
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 17,
                        color: semantic.textSecondary,
                      ),
                    ],
                  ),
                ),
              ),
            if (entries.length > 4 && onViewAll != null) ...[
              const SizedBox(height: 6),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  onPressed: onViewAll,
                  icon: const Icon(Icons.history_rounded, size: 16),
                  label: Text('View all ${entries.length} weigh-ins'),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildChart(
    BuildContext context,
    ThemeData theme,
    AppSemanticColors semantic,
  ) {
    final spots = List<FlSpot>.generate(
      entries.length,
      (i) => FlSpot(i.toDouble(), entries[i].weightKg),
    );

    final weights = entries.map((e) => e.weightKg).toList();
    final minVal = weights.reduce(math.min);
    final maxVal = weights.reduce(math.max);
    final minY = (minVal - 1.2).floorToDouble();
    final maxY = math.max(minY + 3.0, (maxVal + 1.2).ceilToDouble());
    final yRange = maxY - minY;
    final yInterval = yRange <= 4 ? 1.0 : (yRange / 3).ceilToDouble();

    final isSingle = entries.length == 1;
    final minX = isSingle ? -0.5 : 0.0;
    final maxX = isSingle ? 0.5 : (entries.length - 1).toDouble();
    final xStep = entries.length <= 4 ? 1 : (entries.length / 4).ceil();

    return LineChart(
      LineChartData(
        minX: minX,
        maxX: maxX,
        minY: minY,
        maxY: maxY,
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: yInterval,
          getDrawingHorizontalLine: (_) => FlLine(
            color: semantic.border,
            strokeWidth: 1,
            dashArray: const [4, 4],
          ),
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 40,
              interval: yInterval,
              getTitlesWidget: (value, meta) {
                return SideTitleWidget(
                  meta: meta,
                  space: 6,
                  child: Text(
                    '${value.toStringAsFixed(0)}kg',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: semantic.textSecondary,
                      fontSize: 10,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                );
              },
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 26,
              interval: 1,
              getTitlesWidget: (value, meta) {
                final idx = value.round();
                if ((value - idx).abs() > 0.01) return const SizedBox.shrink();
                if (idx < 0 || idx >= entries.length) {
                  return const SizedBox.shrink();
                }
                if (!isSingle &&
                    idx != 0 &&
                    idx != entries.length - 1 &&
                    idx % xStep != 0) {
                  return const SizedBox.shrink();
                }
                return SideTitleWidget(
                  meta: meta,
                  space: 6,
                  child: Text(
                    TimeUtils.formatShortDate(entries[idx].recordedAt),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: semantic.textSecondary,
                      fontSize: 10,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        lineTouchData: LineTouchData(
          handleBuiltInTouches: true,
          touchSpotThreshold: 22,
          touchCallback: (event, touchResponse) {
            if (event is! FlTapUpEvent) return;
            final spots = touchResponse?.lineBarSpots;
            if (spots == null || spots.isEmpty) return;
            final idx = spots.first.spotIndex.clamp(0, entries.length - 1);
            onSelectEntry(entries[idx]);
          },
          touchTooltipData: LineTouchTooltipData(
            getTooltipColor: (_) => theme.colorScheme.onSurface,
            tooltipBorderRadius: BorderRadius.circular(10),
            getTooltipItems: (touchedSpots) {
              return touchedSpots.map((spot) {
                final idx = spot.x.round().clamp(0, entries.length - 1);
                final entry = entries[idx];
                final bmiText = heightCm > 0
                    ? ' · BMI ${entry.bmiForHeight(heightCm).toStringAsFixed(1)}'
                    : '';
                return LineTooltipItem(
                  '${entry.weightKg.toStringAsFixed(1)} kg$bmiText\n${TimeUtils.formatShortDate(entry.recordedAt)}',
                  TextStyle(
                    color: theme.colorScheme.surface,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                );
              }).toList();
            },
          ),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            preventCurveOverShooting: true,
            color: theme.colorScheme.primary,
            barWidth: 2.5,
            isStrokeCapRound: true,
            dotData: FlDotData(
              show: true,
              getDotPainter: (spot, percent, barData, index) {
                return FlDotCirclePainter(
                  radius: 4,
                  color: theme.colorScheme.primary,
                  strokeWidth: 2,
                  strokeColor: theme.colorScheme.surface,
                );
              },
            ),
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  theme.colorScheme.primary.withValues(alpha: 0.14),
                  theme.colorScheme.primary.withValues(alpha: 0.0),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
