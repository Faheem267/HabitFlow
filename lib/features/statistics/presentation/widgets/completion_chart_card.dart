import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';

import '../../../../core/utils/date_formatter.dart';
import '../../domain/models/statistics_models.dart';

class CompletionChartCard extends StatelessWidget {
  const CompletionChartCard({super.key, required this.summary});

  final RangeSummary summary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final points = summary.points;
    final maxCount = points.fold<int>(
      0,
      (max, point) => point.completedCount > max ? point.completedCount : max,
    );
    final hasData = maxCount > 0;
    final labelStep = (points.length / 6).ceil().clamp(1, points.length);
    final yInterval = maxCount <= 4 ? 1.0 : (maxCount / 4).ceil().toDouble();
    final totalInChart = points.fold<int>(
      0,
      (sum, point) => sum + point.completedCount,
    );
    final activePeriods = points
        .where((point) => point.completedCount > 0)
        .length;
    final periodUnit = summary.granularity == ChartGranularity.daily
        ? 'day'
        : 'week';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Completion Overview', style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              summary.caption,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '$totalInChart completions · '
              '$activePeriods active '
              '${activePeriods == 1 ? periodUnit : '${periodUnit}s'}',
              style: theme.textTheme.labelLarge?.copyWith(
                color: colorScheme.primary,
              ),
            ),
            const SizedBox(height: 16),
            if (!hasData)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 48),
                child: Center(
                  child: Text(
                    'No completions in this range yet.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            else
              SizedBox(
                height: 200,
                child: BarChart(
                  BarChartData(
                    maxY: maxCount.toDouble() + 1,
                    minY: 0,
                    barTouchData: BarTouchData(enabled: false),
                    gridData: FlGridData(
                      show: true,
                      drawVerticalLine: false,
                      horizontalInterval: yInterval,
                      getDrawingHorizontalLine: (value) => FlLine(
                        color: colorScheme.outlineVariant,
                        strokeWidth: 1,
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
                          reservedSize: 28,
                          interval: yInterval,
                          getTitlesWidget: (value, meta) {
                            if (value == 0 || value > maxCount) {
                              return const SizedBox.shrink();
                            }
                            return Text(
                              value.toInt().toString(),
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            );
                          },
                        ),
                      ),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 28,
                          interval: 1,
                          getTitlesWidget: (value, meta) {
                            final index = value.round();
                            if (index < 0 || index >= points.length) {
                              return const SizedBox.shrink();
                            }
                            if (index % labelStep != 0 &&
                                index != points.length - 1) {
                              return const SizedBox.shrink();
                            }
                            final point = points[index];
                            final label =
                                summary.granularity == ChartGranularity.daily
                                ? '${point.date.day}'
                                : DateFormatter.shortMonthDay(point.date);
                            return Text(
                              label,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    barGroups: [
                      for (var i = 0; i < points.length; i++)
                        BarChartGroupData(
                          x: i,
                          barRods: [
                            BarChartRodData(
                              toY: points[i].completedCount.toDouble(),
                              color: colorScheme.primary,
                              width: 14,
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(4),
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                  duration: Duration.zero,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
