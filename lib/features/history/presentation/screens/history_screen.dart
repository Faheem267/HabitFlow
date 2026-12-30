import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/date_utils.dart';
import '../../../habits/presentation/providers/habit_completion_providers.dart';
import '../../../habits/presentation/providers/habit_providers.dart';
import '../../../settings/presentation/providers/settings_providers.dart';
import '../providers/history_providers.dart';
import '../widgets/habit_calendar.dart';
import '../widgets/selected_date_habits.dart';

class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final today = AppDateUtils.normalizeDate(ref.watch(referenceDateProvider));
    final selectedDate = ref.watch(selectedHistoryDateProvider);
    final month = ref.watch(historyCalendarMonthProvider);
    final weekStart = ref.watch(appSettingsProvider).weekStart;
    final completionCounts = ref.watch(calendarCompletionCountsProvider);
    final habitsAsync = ref.watch(habitsProvider);
    final completionsAsync = ref.watch(historyCompletionsProvider);
    final details = ref.watch(selectedDateHistoryProvider);

    void selectDate(DateTime date) {
      ref.read(selectedHistoryDateProvider.notifier).select(date);
      final targetMonth = AppDateUtils.startOfMonth(date);
      if (!AppDateUtils.isSameCalendarDay(targetMonth, month)) {
        ref.read(historyCalendarMonthProvider.notifier).select(targetMonth);
      }
    }

    return SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final horizontalPadding = constraints.maxWidth > 720 ? 28.0 : 20.0;
          return Align(
            alignment: Alignment.topCenter,
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                horizontalPadding,
                20,
                horizontalPadding,
                24,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('History', style: theme.textTheme.headlineSmall),
                    const SizedBox(height: 6),
                    Text(
                      'Review your daily and weekly completion history.',
                      style: theme.textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 20),
                    HabitCalendar(
                      month: month,
                      selectedDate: selectedDate,
                      today: today,
                      completionCounts: completionCounts,
                      weekStart: weekStart,
                      onMonthChanged: (next) => ref
                          .read(historyCalendarMonthProvider.notifier)
                          .select(next),
                      onDateSelected: selectDate,
                    ),
                    const SizedBox(height: 16),
                    if (habitsAsync.hasError || completionsAsync.hasError)
                      _HistoryErrorState(
                        onRetry: () {
                          ref.invalidate(habitsProvider);
                          ref.invalidate(historyCompletionsProvider);
                        },
                      )
                    else if (details == null)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.symmetric(vertical: 32),
                          child: CircularProgressIndicator(),
                        ),
                      )
                    else
                      SelectedDateHabits(history: details),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _HistoryErrorState extends StatelessWidget {
  const _HistoryErrorState({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Icon(Icons.error_outline, color: theme.colorScheme.error, size: 36),
            const SizedBox(height: 12),
            Text(
              'Unable to load history.',
              style: theme.textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Please check your device storage and try again.',
              style: theme.textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton(onPressed: onRetry, child: const Text('Try again')),
          ],
        ),
      ),
    );
  }
}
