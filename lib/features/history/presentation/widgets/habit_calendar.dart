import 'package:flutter/material.dart';

import '../../../../core/utils/date_formatter.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../settings/domain/models/app_settings.dart';

/// A Material 3 monthly calendar driven by real completion records.
class HabitCalendar extends StatelessWidget {
  const HabitCalendar({
    super.key,
    required this.month,
    required this.selectedDate,
    required this.today,
    required this.completionCounts,
    required this.weekStart,
    required this.onMonthChanged,
    required this.onDateSelected,
  });

  final DateTime month;
  final DateTime selectedDate;
  final DateTime today;
  final Map<String, int> completionCounts;
  final WeekStart weekStart;
  final ValueChanged<DateTime> onMonthChanged;
  final ValueChanged<DateTime> onDateSelected;

  static const List<String> _weekdayLabels = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final firstWeekday = weekStart.firstWeekday;
    final monthStart = AppDateUtils.startOfMonth(month);
    final daysInMonth = AppDateUtils.endOfMonth(month).day;
    final leadingBlanks = (monthStart.weekday - firstWeekday) % 7;
    final weekdayOrder = [
      for (var i = 0; i < 7; i++) (firstWeekday - 1 + i) % 7,
    ];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                IconButton(
                  tooltip: 'Previous month',
                  onPressed: () =>
                      onMonthChanged(AppDateUtils.monthStartOffset(month, -1)),
                  icon: const Icon(Icons.chevron_left_rounded),
                ),
                Expanded(
                  child: Text(
                    DateFormatter.monthYear(month),
                    style: theme.textTheme.titleMedium,
                    textAlign: TextAlign.center,
                  ),
                ),
                IconButton(
                  tooltip: 'Next month',
                  onPressed: () =>
                      onMonthChanged(AppDateUtils.monthStartOffset(month, 1)),
                  icon: const Icon(Icons.chevron_right_rounded),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                for (final index in weekdayOrder)
                  Expanded(
                    child: Center(
                      child: Text(
                        _weekdayLabels[index],
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 7,
                mainAxisExtent: 48,
              ),
              itemCount: leadingBlanks + daysInMonth,
              itemBuilder: (context, index) {
                if (index < leadingBlanks) return const SizedBox.shrink();
                final day = index - leadingBlanks + 1;
                final date = DateTime(monthStart.year, monthStart.month, day);
                final key = AppDateUtils.getDateKey(date);
                final isSelected = AppDateUtils.isSameCalendarDay(
                  date,
                  selectedDate,
                );
                final isToday = AppDateUtils.isSameCalendarDay(date, today);
                final count = completionCounts[key] ?? 0;
                final hasIndicator = count > 0 && !date.isAfter(today);

                return _CalendarDay(
                  date: date,
                  day: day,
                  isSelected: isSelected,
                  isToday: isToday,
                  hasIndicator: hasIndicator,
                  count: count,
                  onTap: () => onDateSelected(date),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _CalendarDay extends StatelessWidget {
  const _CalendarDay({
    required this.date,
    required this.day,
    required this.isSelected,
    required this.isToday,
    required this.hasIndicator,
    required this.count,
    required this.onTap,
  });

  final DateTime date;
  final int day;
  final bool isSelected;
  final bool isToday;
  final bool hasIndicator;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final foreground = isSelected
        ? colorScheme.onPrimary
        : isToday
        ? colorScheme.primary
        : colorScheme.onSurface;
    final label =
        '${DateFormatter.longDate(date)}'
        '${isSelected ? ', selected' : ''}'
        '${isToday ? ', today' : ''}'
        '${hasIndicator ? ', $count completions' : ''}';

    return Semantics(
      button: true,
      selected: isSelected,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Center(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 120),
            width: 38,
            height: 42,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: isSelected
                  ? colorScheme.primary
                  : isToday
                  ? colorScheme.primaryContainer
                  : null,
              borderRadius: BorderRadius.circular(14),
              border: isToday && !isSelected
                  ? Border.all(color: colorScheme.primary)
                  : null,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '$day',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: foreground,
                    fontWeight: isSelected || isToday
                        ? FontWeight.w700
                        : FontWeight.w500,
                  ),
                ),
                if (hasIndicator) ...[
                  const SizedBox(height: 2),
                  Container(
                    width: 5,
                    height: 5,
                    decoration: BoxDecoration(
                      color: isSelected
                          ? colorScheme.onPrimary
                          : colorScheme.primary,
                      shape: BoxShape.circle,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
