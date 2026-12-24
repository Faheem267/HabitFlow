import '../../../../core/utils/date_utils.dart';
import '../models/habit_completion.dart';
import '../models/habit_frequency.dart';
import '../models/habit_streak.dart';

/// Deterministic completion and streak rules for daily and weekly habits.
///
/// All calculations depend only on the provided [referenceDate], never on
/// `DateTime.now()`, and ignore future completion dates.
class HabitStreakCalculator {
  const HabitStreakCalculator();

  bool isCompletedForPeriod({
    required int habitId,
    required HabitFrequency frequency,
    required Iterable<HabitCompletion> completions,
    required DateTime referenceDate,
  }) {
    final normalizedReference = AppDateUtils.normalizeDate(referenceDate);
    switch (frequency) {
      case HabitFrequency.daily:
        return _dailyDates(
          habitId: habitId,
          completions: completions,
          referenceDate: normalizedReference,
        ).contains(AppDateUtils.getDateKey(normalizedReference));
      case HabitFrequency.weekly:
        return _weekKeys(
          habitId: habitId,
          completions: completions,
          referenceDate: normalizedReference,
        ).contains(AppDateUtils.getIsoWeekKey(normalizedReference));
    }
  }

  HabitStreak calculate({
    required int habitId,
    required HabitFrequency frequency,
    required Iterable<HabitCompletion> completions,
    required DateTime referenceDate,
  }) {
    final normalizedReference = AppDateUtils.normalizeDate(referenceDate);
    switch (frequency) {
      case HabitFrequency.daily:
        return _calculateDaily(
          habitId: habitId,
          completions: completions,
          referenceDate: normalizedReference,
        );
      case HabitFrequency.weekly:
        return _calculateWeekly(
          habitId: habitId,
          completions: completions,
          referenceDate: normalizedReference,
        );
    }
  }

  HabitStreak _calculateDaily({
    required int habitId,
    required Iterable<HabitCompletion> completions,
    required DateTime referenceDate,
  }) {
    final dateKeys = _dailyDates(
      habitId: habitId,
      completions: completions,
      referenceDate: referenceDate,
    );
    if (dateKeys.isEmpty) return const HabitStreak();

    final sortedKeys = dateKeys.toList()..sort();
    var longest = 1;
    var run = 1;
    for (var i = 1; i < sortedKeys.length; i++) {
      final previous = _parseDateKey(sortedKeys[i - 1]);
      final current = _parseDateKey(sortedKeys[i]);
      if (AppDateUtils.isSameCalendarDay(
        _addCalendarDays(previous, 1),
        current,
      )) {
        run++;
        if (run > longest) longest = run;
      } else {
        run = 1;
      }
    }

    final currentKey = AppDateUtils.getDateKey(referenceDate);
    final yesterdayKey = AppDateUtils.getDateKey(
      _addCalendarDays(referenceDate, -1),
    );
    final anchorKey = dateKeys.contains(currentKey)
        ? currentKey
        : dateKeys.contains(yesterdayKey)
        ? yesterdayKey
        : null;
    if (anchorKey == null) return HabitStreak(longestStreak: longest);

    var current = 0;
    var cursorKey = anchorKey;
    while (dateKeys.contains(cursorKey)) {
      current++;
      cursorKey = AppDateUtils.getDateKey(
        _addCalendarDays(_parseDateKey(cursorKey), -1),
      );
    }
    return HabitStreak(currentStreak: current, longestStreak: longest);
  }

  HabitStreak _calculateWeekly({
    required int habitId,
    required Iterable<HabitCompletion> completions,
    required DateTime referenceDate,
  }) {
    final weekKeys = _weekKeys(
      habitId: habitId,
      completions: completions,
      referenceDate: referenceDate,
    );
    if (weekKeys.isEmpty) return const HabitStreak();

    final sortedKeys = weekKeys.toList()..sort();
    var longest = 1;
    var run = 1;
    for (var i = 1; i < sortedKeys.length; i++) {
      final previousStart = _weekStartFromKey(sortedKeys[i - 1]);
      final currentStart = _weekStartFromKey(sortedKeys[i]);
      if (AppDateUtils.isSameCalendarDay(
        _addCalendarDays(previousStart, 7),
        currentStart,
      )) {
        run++;
        if (run > longest) longest = run;
      } else {
        run = 1;
      }
    }

    final currentWeekKey = AppDateUtils.getIsoWeekKey(referenceDate);
    final previousWeekKey = AppDateUtils.getIsoWeekKey(
      _addCalendarDays(referenceDate, -7),
    );
    final anchorKey = weekKeys.contains(currentWeekKey)
        ? currentWeekKey
        : weekKeys.contains(previousWeekKey)
        ? previousWeekKey
        : null;
    if (anchorKey == null) return HabitStreak(longestStreak: longest);

    var current = 0;
    var cursorKey = anchorKey;
    while (weekKeys.contains(cursorKey)) {
      current++;
      cursorKey = AppDateUtils.getIsoWeekKey(
        _addCalendarDays(_weekStartFromKey(cursorKey), -7),
      );
    }
    return HabitStreak(currentStreak: current, longestStreak: longest);
  }

  Set<String> _dailyDates({
    required int habitId,
    required Iterable<HabitCompletion> completions,
    required DateTime referenceDate,
  }) {
    return completions
        .where(
          (completion) =>
              completion.habitId == habitId &&
              !AppDateUtils.normalizeDate(
                completion.completedOn,
              ).isAfter(referenceDate),
        )
        .map((completion) => AppDateUtils.getDateKey(completion.completedOn))
        .toSet();
  }

  Set<String> _weekKeys({
    required int habitId,
    required Iterable<HabitCompletion> completions,
    required DateTime referenceDate,
  }) {
    return completions
        .where(
          (completion) =>
              completion.habitId == habitId &&
              !AppDateUtils.normalizeDate(
                completion.completedOn,
              ).isAfter(referenceDate),
        )
        .map((completion) => AppDateUtils.getIsoWeekKey(completion.completedOn))
        .toSet();
  }

  DateTime _parseDateKey(String key) {
    final parts = key.split('-');
    return DateTime(
      int.parse(parts[0]),
      int.parse(parts[1]),
      int.parse(parts[2]),
    );
  }

  DateTime _weekStartFromKey(String key) {
    final parts = key.split('-W');
    return AppDateUtils.startOfIsoWeekYearWeek(
      int.parse(parts[0]),
      int.parse(parts[1]),
    );
  }

  /// Calendar-day arithmetic that is safe across months, leap years and DST.
  DateTime _addCalendarDays(DateTime date, int days) {
    return DateTime(date.year, date.month, date.day + days);
  }
}
