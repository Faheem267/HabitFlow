import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/date_utils.dart';
import '../../../habits/domain/models/habit_completion.dart';
import '../../../habits/presentation/providers/habit_completion_providers.dart';
import '../../../habits/presentation/providers/habit_providers.dart';
import '../../domain/services/history_summary.dart';

class SelectedHistoryDateNotifier extends Notifier<DateTime> {
  @override
  DateTime build() {
    return AppDateUtils.normalizeDate(ref.read(referenceDateProvider));
  }

  void select(DateTime date) {
    state = AppDateUtils.normalizeDate(date);
  }
}

/// The date whose completion details are shown below the calendar.
final selectedHistoryDateProvider =
    NotifierProvider<SelectedHistoryDateNotifier, DateTime>(
      SelectedHistoryDateNotifier.new,
    );

class HistoryCalendarMonthNotifier extends Notifier<DateTime> {
  @override
  DateTime build() {
    return AppDateUtils.startOfMonth(ref.read(selectedHistoryDateProvider));
  }

  void select(DateTime month) {
    state = AppDateUtils.startOfMonth(month);
  }
}

/// The month currently displayed in the calendar.
final historyCalendarMonthProvider =
    NotifierProvider<HistoryCalendarMonthNotifier, DateTime>(
      HistoryCalendarMonthNotifier.new,
    );

/// Streams only the displayed month's completions (plus the selected date's
/// month when navigation leaves the selected date visible below the calendar).
final historyCompletionsProvider = StreamProvider<List<HabitCompletion>>((ref) {
  final month = ref.watch(historyCalendarMonthProvider);
  final selectedDate = ref.watch(selectedHistoryDateProvider);
  final monthStart = AppDateUtils.startOfMonth(month);
  final monthEnd = AppDateUtils.endOfMonth(month);
  final selectedStart = AppDateUtils.startOfMonth(selectedDate);
  final selectedEnd = AppDateUtils.endOfMonth(selectedDate);
  final start = monthStart.isBefore(selectedStart) ? monthStart : selectedStart;
  final end = monthEnd.isAfter(selectedEnd) ? monthEnd : selectedEnd;
  return ref
      .watch(habitCompletionRepositoryProvider)
      .watchCompletionsForDateRange(start, end);
});

final historySummaryBuilderProvider = Provider<HistorySummaryBuilder>((ref) {
  return HistorySummaryBuilder(ref.watch(habitStreakCalculatorProvider));
});

final selectedDateHistoryProvider = Provider<SelectedDateHistory?>((ref) {
  final selectedDate = ref.watch(selectedHistoryDateProvider);
  final habits = ref.watch(habitsProvider).value;
  final completions = ref.watch(historyCompletionsProvider).value;
  if (habits == null || completions == null) return null;

  return ref
      .watch(historySummaryBuilderProvider)
      .build(
        habits: habits,
        completions: completions,
        selectedDate: selectedDate,
        today: ref.watch(referenceDateProvider),
      );
});

/// Date keys with at least one completion in the displayed month.
/// Future dates are never marked as completed.
final calendarCompletionCountsProvider = Provider<Map<String, int>>((ref) {
  final today = AppDateUtils.normalizeDate(ref.watch(referenceDateProvider));
  final completions =
      ref.watch(historyCompletionsProvider).value ?? const <HabitCompletion>[];
  final counts = <String, int>{};
  for (final completion in completions) {
    final date = AppDateUtils.normalizeDate(completion.completedOn);
    if (date.isAfter(today)) continue;
    final key = AppDateUtils.getDateKey(date);
    counts[key] = (counts[key] ?? 0) + 1;
  }
  return counts;
});
