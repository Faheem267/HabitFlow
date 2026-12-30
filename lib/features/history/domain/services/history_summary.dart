import '../../../../core/utils/date_utils.dart';
import '../../../habits/domain/models/habit.dart';
import '../../../habits/domain/models/habit_completion.dart';
import '../../../habits/domain/services/habit_streak_calculator.dart';

enum HistoryStatus { completed, pending }

class HistoryEntry {
  const HistoryEntry({required this.habit, required this.status});

  final Habit habit;
  final HistoryStatus status;

  bool get isCompleted => status == HistoryStatus.completed;
}

/// Completion information for one selected local calendar date.
class SelectedDateHistory {
  const SelectedDateHistory({
    required this.date,
    required this.entries,
    required this.completionCount,
  });

  final DateTime date;
  final List<HistoryEntry> entries;
  final int completionCount;

  List<HistoryEntry> get completedEntries =>
      entries.where((entry) => entry.isCompleted).toList(growable: false);

  List<HistoryEntry> get pendingEntries =>
      entries.where((entry) => !entry.isCompleted).toList(growable: false);

  bool get hasNoHistory => completionCount == 0 && entries.isEmpty;
}

/// Builds selected-date history using the Day 3 period completion rules.
class HistorySummaryBuilder {
  const HistorySummaryBuilder(this._calculator);

  final HabitStreakCalculator _calculator;

  SelectedDateHistory build({
    required List<Habit> habits,
    required Iterable<HabitCompletion> completions,
    required DateTime selectedDate,
    required DateTime today,
  }) {
    final date = AppDateUtils.normalizeDate(selectedDate);
    final currentDay = AppDateUtils.normalizeDate(today);

    // Future dates never have completion history.
    if (date.isAfter(currentDay)) {
      return SelectedDateHistory(
        date: date,
        entries: const [],
        completionCount: 0,
      );
    }

    final visibleCompletions = completions
        .where(
          (completion) =>
              !AppDateUtils.normalizeDate(completion.completedOn).isAfter(date),
        )
        .toList(growable: false);

    final completionCount = visibleCompletions
        .where(
          (completion) =>
              AppDateUtils.isSameCalendarDay(completion.completedOn, date),
        )
        .length;

    // Habits created after the selected date did not exist on that date.
    final entries = habits
        .where(
          (habit) => !AppDateUtils.normalizeDate(habit.createdAt).isAfter(date),
        )
        .map(
          (habit) => HistoryEntry(
            habit: habit,
            status:
                _calculator.isCompletedForPeriod(
                  habitId: habit.id,
                  frequency: habit.frequency,
                  completions: visibleCompletions,
                  referenceDate: date,
                )
                ? HistoryStatus.completed
                : HistoryStatus.pending,
          ),
        )
        .toList(growable: false);

    return SelectedDateHistory(
      date: date,
      entries: entries,
      completionCount: completionCount,
    );
  }
}
