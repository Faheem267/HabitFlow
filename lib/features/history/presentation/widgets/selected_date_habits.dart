import 'package:flutter/material.dart';

import '../../../../core/utils/date_formatter.dart';
import '../../../habits/domain/models/habit_frequency.dart';
import '../../../habits/presentation/widgets/habit_presets.dart';
import '../../domain/services/history_summary.dart';

class SelectedDateHabits extends StatelessWidget {
  const SelectedDateHabits({super.key, required this.history});

  final SelectedDateHistory history;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final completed = history.completedEntries;
    final pending = history.pendingEntries;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              DateFormatter.longDate(history.date),
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            Text(
              history.completionCount == 0
                  ? 'No completion history for this date.'
                  : '${history.completionCount} completion'
                        '${history.completionCount == 1 ? '' : 's'} recorded',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            if (completed.isNotEmpty) ...[
              const SizedBox(height: 16),
              _SectionLabel(
                label: 'Completed habits (${completed.length})',
                color: colorScheme.primary,
              ),
              const SizedBox(height: 8),
              ...completed.map(
                (entry) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _HistoryHabitRow(entry: entry),
                ),
              ),
            ],
            if (pending.isNotEmpty) ...[
              const SizedBox(height: 16),
              _SectionLabel(
                label: 'Incomplete habits (${pending.length})',
                color: colorScheme.onSurfaceVariant,
              ),
              const SizedBox(height: 8),
              ...pending.map(
                (entry) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _HistoryHabitRow(entry: entry),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: Theme.of(context).textTheme.labelLarge?.copyWith(
        color: color,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

class _HistoryHabitRow extends StatelessWidget {
  const _HistoryHabitRow({required this.entry});

  final HistoryEntry entry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final habit = entry.habit;
    final color = Color(habit.color);
    final isCompleted = entry.isCompleted;

    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            HabitPresets.iconFor(habit.iconKey),
            size: 20,
            color: color,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(habit.title, style: theme.textTheme.bodyLarge),
              const SizedBox(height: 2),
              Text(
                habit.frequency.label,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: isCompleted
                ? color.withValues(alpha: 0.16)
                : colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            isCompleted ? 'Completed' : 'Pending',
            style: theme.textTheme.labelMedium?.copyWith(
              color: isCompleted ? color : colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
