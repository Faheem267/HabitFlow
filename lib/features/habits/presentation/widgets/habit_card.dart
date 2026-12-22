import 'package:flutter/material.dart';

import '../../domain/models/habit.dart';
import '../../domain/models/habit_frequency.dart';
import 'habit_presets.dart';

class HabitCard extends StatelessWidget {
  const HabitCard({super.key, required this.habit, this.onEdit, this.onDelete});

  final Habit habit;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = Color(habit.color);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(HabitPresets.iconFor(habit.iconKey), color: color),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(habit.title, style: theme.textTheme.titleMedium),
                  if (habit.description != null) ...[
                    const SizedBox(height: 4),
                    Text(habit.description!, style: theme.textTheme.bodyMedium),
                  ],
                  const SizedBox(height: 10),
                  _FrequencyChip(label: habit.frequency.label),
                ],
              ),
            ),
            PopupMenuButton<_HabitAction>(
              onSelected: (action) {
                switch (action) {
                  case _HabitAction.edit:
                    onEdit?.call();
                  case _HabitAction.delete:
                    onDelete?.call();
                }
              },
              itemBuilder: (context) => const [
                PopupMenuItem(
                  value: _HabitAction.edit,
                  child: Row(
                    children: [
                      Icon(Icons.edit_outlined, size: 20),
                      SizedBox(width: 12),
                      Text('Edit'),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: _HabitAction.delete,
                  child: Row(
                    children: [
                      Icon(Icons.delete_outline, size: 20),
                      SizedBox(width: 12),
                      Text('Delete'),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

enum _HabitAction { edit, delete }

class _FrequencyChip extends StatelessWidget {
  const _FrequencyChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: theme.textTheme.labelLarge?.copyWith(
          color: colorScheme.onSecondaryContainer,
        ),
      ),
    );
  }
}
