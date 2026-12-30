import 'package:flutter/material.dart';

import '../../../habits/domain/models/habit.dart';
import '../../../habits/domain/models/habit_frequency.dart';
import '../../../habits/presentation/widgets/habit_presets.dart';
import '../../domain/models/statistics_models.dart';

class HabitPerformanceCard extends StatelessWidget {
  const HabitPerformanceCard({
    super.key,
    required this.habit,
    required this.statistics,
  });

  final Habit habit;
  final HabitStatistics statistics;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final color = Color(habit.color);
    final rateLabel = statistics.isNew
        ? 'New'
        : '${(statistics.completionRate * 100).round()}%';
    final periodUnit = habit.frequency == HabitFrequency.daily
        ? 'days'
        : 'weeks';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    HabitPresets.iconFor(habit.iconKey),
                    color: color,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(habit.title, style: theme.textTheme.titleMedium),
                      const SizedBox(height: 2),
                      Text(
                        '${habit.frequency.label} · '
                        '${statistics.completedPeriods} of '
                        '${statistics.eligiblePeriods} $periodUnit',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    rateLabel,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: colorScheme.onPrimaryContainer,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _MetricChip(
                  label: '${statistics.currentStreak} current streak',
                  foreground: colorScheme.primary,
                  background: colorScheme.primaryContainer,
                ),
                _MetricChip(
                  label: '${statistics.longestStreak} longest streak',
                ),
                _MetricChip(
                  label: '${statistics.totalCompletions} completions',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricChip extends StatelessWidget {
  const _MetricChip({required this.label, this.background, this.foreground});

  final String label;
  final Color? background;
  final Color? foreground;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: background ?? colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: foreground ?? colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
