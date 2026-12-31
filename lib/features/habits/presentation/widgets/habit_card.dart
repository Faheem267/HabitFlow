import 'package:flutter/material.dart';

import '../../domain/models/habit.dart';
import '../../domain/models/habit_frequency.dart';
import 'habit_presets.dart';

class HabitCard extends StatelessWidget {
  const HabitCard({
    super.key,
    required this.habit,
    required this.isCompleted,
    this.currentStreak = 0,
    this.isSaving = false,
    this.onToggleCompletion,
    this.onEdit,
    this.onDelete,
  });

  final Habit habit;
  final bool isCompleted;
  final int currentStreak;
  final bool isSaving;
  final VoidCallback? onToggleCompletion;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final color = Color(habit.color);
    final isDaily = habit.frequency == HabitFrequency.daily;
    final periodLabel = isDaily ? 'today' : 'this week';
    final statusLabel = isCompleted
        ? 'Completed $periodLabel'
        : 'Pending $periodLabel';
    final completionLabel = isCompleted
        ? 'Undo completion for ${habit.title} ($periodLabel)'
        : 'Mark ${habit.title} as complete ($periodLabel)';
    final streakUnit = isDaily ? 'day' : 'week';

    return Card(
      color: isCompleted ? color.withValues(alpha: 0.06) : null,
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
                  Text(
                    habit.title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: isCompleted ? colorScheme.onSurfaceVariant : null,
                    ),
                  ),
                  if (habit.description != null) ...[
                    const SizedBox(height: 4),
                    Text(habit.description!, style: theme.textTheme.bodyMedium),
                  ],
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      _StatusChip(
                        label: habit.frequency.label,
                        background: colorScheme.secondaryContainer,
                        foreground: colorScheme.onSecondaryContainer,
                      ),
                      _StatusChip(
                        label: statusLabel,
                        background: isCompleted
                            ? color.withValues(alpha: 0.18)
                            : colorScheme.surfaceContainerHighest,
                        foreground: isCompleted
                            ? color
                            : colorScheme.onSurfaceVariant,
                      ),
                      if (currentStreak > 0)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.local_fire_department_outlined,
                              size: 15,
                              color: color,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              '$currentStreak $streakUnit streak',
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ],
              ),
            ),
            Semantics(
              button: true,
              enabled: !isSaving,
              label: completionLabel,
              child: IconButton(
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                onPressed: isSaving ? null : onToggleCompletion,
                tooltip: completionLabel,
                visualDensity: VisualDensity.compact,
                icon: isCompleted
                    ? Icon(Icons.check_circle, color: color)
                    : Icon(
                        Icons.radio_button_unchecked,
                        color: colorScheme.outline,
                      ),
              ),
            ),
            PopupMenuButton<_HabitAction>(
              tooltip: 'More options for ${habit.title}',
              icon: const Icon(Icons.more_vert),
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

class _StatusChip extends StatelessWidget {
  const _StatusChip({
    required this.label,
    required this.background,
    required this.foreground,
  });

  final String label;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: Theme.of(
          context,
        ).textTheme.labelLarge?.copyWith(color: foreground),
      ),
    );
  }
}
