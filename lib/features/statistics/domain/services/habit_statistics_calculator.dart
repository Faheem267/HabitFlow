import '../../../../core/utils/date_formatter.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../habits/domain/models/habit.dart';
import '../../../habits/domain/models/habit_completion.dart';
import '../../../habits/domain/models/habit_frequency.dart';
import '../../../habits/domain/models/habit_streak.dart';
import '../../../habits/domain/services/habit_streak_calculator.dart';
import '../../../habits/domain/services/habit_tracking_summary.dart';
import '../models/statistics_models.dart';

/// Deterministic statistics derived from saved habits and completions.
///
/// Reuses the Day 3 streak calculator and period rules; every calculation uses
/// the explicit [referenceDate] and ignores future completion records.
class HabitStatisticsCalculator {
  const HabitStatisticsCalculator([
    this._streakCalculator = const HabitStreakCalculator(),
  ]);

  final HabitStreakCalculator _streakCalculator;

  StatisticsSnapshot build({
    required List<Habit> habits,
    required Iterable<HabitCompletion> completions,
    required DateTime referenceDate,
    required StatisticsDateRange range,
  }) {
    final reference = AppDateUtils.normalizeDate(referenceDate);
    final habitIds = habits.map((habit) => habit.id).toSet();
    final creationByHabitId = {
      for (final habit in habits)
        habit.id: AppDateUtils.normalizeDate(habit.createdAt),
    };

    final validCompletions = completions
        .where(
          (completion) =>
              habitIds.contains(completion.habitId) &&
              !AppDateUtils.normalizeDate(
                completion.completedOn,
              ).isAfter(reference) &&
              !AppDateUtils.normalizeDate(
                completion.completedOn,
              ).isBefore(creationByHabitId[completion.habitId]!),
        )
        .toList(growable: false);

    final streakByHabitId = <int, HabitStreak>{};
    final perHabit = <HabitStatistics>[];
    var activeHabits = 0;
    var bestCurrentStreak = 0;

    for (final habit in habits) {
      final own = validCompletions
          .where((completion) => completion.habitId == habit.id)
          .toList(growable: false);
      final streak = _streakCalculator.calculate(
        habitId: habit.id,
        frequency: habit.frequency,
        completions: validCompletions,
        referenceDate: reference,
      );
      streakByHabitId[habit.id] = streak;
      if (streak.currentStreak > 0) activeHabits++;
      if (streak.currentStreak > bestCurrentStreak) {
        bestCurrentStreak = streak.currentStreak;
      }

      final (eligiblePeriods, completedPeriods) = _completionRateCounts(
        habit: habit,
        completions: own,
        reference: reference,
      );
      final rate = eligiblePeriods == 0
          ? 0.0
          : (completedPeriods / eligiblePeriods).clamp(0.0, 1.0);

      perHabit.add(
        HabitStatistics(
          habitId: habit.id,
          totalCompletions: own.length,
          currentStreak: streak.currentStreak,
          longestStreak: streak.longestStreak,
          completionRate: rate,
          eligiblePeriods: eligiblePeriods,
          completedPeriods: completedPeriods,
        ),
      );
    }

    final trackingSummary = HabitTrackingSummaryBuilder(_streakCalculator)
        .build(
          habits: habits,
          completions: validCompletions,
          referenceDate: reference,
        );

    final rangeSummary = _buildRangeSummary(
      range: range,
      habits: habits,
      completions: validCompletions,
      reference: reference,
    );

    return StatisticsSnapshot(
      overview: StatisticsOverview(
        totalHabits: habits.length,
        totalCompletions: validCompletions.length,
        activeHabits: activeHabits,
        bestCurrentStreak: bestCurrentStreak,
      ),
      breakdown: CompletionBreakdown(
        dailyCompleted: trackingSummary.dailyCompleted,
        dailyTotal: trackingSummary.dailyTotal,
        weeklyCompleted: trackingSummary.weeklyCompleted,
        weeklyTotal: trackingSummary.weeklyTotal,
      ),
      rangeSummary: rangeSummary,
      habitStatistics: perHabit,
    );
  }

  (int, int) _completionRateCounts({
    required Habit habit,
    required List<HabitCompletion> completions,
    required DateTime reference,
  }) {
    final creation = AppDateUtils.normalizeDate(habit.createdAt);
    switch (habit.frequency) {
      case HabitFrequency.daily:
        if (creation.isAfter(reference)) return (0, 0);
        final eligible = AppDateUtils.daysInclusive(creation, reference);
        final completed = completions
            .map(
              (completion) => AppDateUtils.getDateKey(completion.completedOn),
            )
            .toSet()
            .where(
              (key) =>
                  key.compareTo(AppDateUtils.getDateKey(creation)) >= 0 &&
                  key.compareTo(AppDateUtils.getDateKey(reference)) <= 0,
            )
            .length;
        return (eligible, completed);

      case HabitFrequency.weekly:
        final creationWeek = AppDateUtils.startOfIsoWeek(creation);
        final referenceWeek = AppDateUtils.startOfIsoWeek(reference);
        if (creationWeek.isAfter(referenceWeek)) return (0, 0);
        final eligible =
            ((referenceWeek.difference(creationWeek).inDays) ~/ 7) + 1;
        final completed = completions
            .map(
              (completion) =>
                  AppDateUtils.startOfIsoWeek(completion.completedOn),
            )
            .toSet()
            .where(
              (week) =>
                  !week.isBefore(creationWeek) && !week.isAfter(referenceWeek),
            )
            .length;
        return (eligible, completed);
    }
  }

  RangeSummary _buildRangeSummary({
    required StatisticsDateRange range,
    required List<Habit> habits,
    required List<HabitCompletion> completions,
    required DateTime reference,
  }) {
    final start = switch (range) {
      StatisticsDateRange.last7Days => _addCalendarDays(reference, -6),
      StatisticsDateRange.last30Days => _addCalendarDays(reference, -29),
      StatisticsDateRange.allTime => _allTimeStart(
        habits: habits,
        completions: completions,
        reference: reference,
      ),
    };

    final inRange = completions
        .where(
          (completion) =>
              !AppDateUtils.normalizeDate(
                completion.completedOn,
              ).isBefore(start) &&
              !AppDateUtils.normalizeDate(
                completion.completedOn,
              ).isAfter(reference),
        )
        .toList(growable: false);

    final activeDays = inRange
        .map((completion) => AppDateUtils.getDateKey(completion.completedOn))
        .toSet()
        .length;

    final isWeekly = range == StatisticsDateRange.allTime;
    final (points, truncated) = isWeekly
        ? _weeklyPoints(inRange, start, reference)
        : (_dailyPoints(inRange, start, reference), false);
    final caption = switch (range) {
      StatisticsDateRange.last7Days => 'Daily · Last 7 days',
      StatisticsDateRange.last30Days => 'Daily · Last 30 days',
      StatisticsDateRange.allTime =>
        truncated ? 'Weekly · Last 52 weeks' : 'Weekly · All time',
    };

    return RangeSummary(
      range: range,
      start: start,
      end: reference,
      completions: inRange.length,
      activeDays: activeDays,
      points: points,
      granularity: isWeekly ? ChartGranularity.weekly : ChartGranularity.daily,
      caption: caption,
    );
  }

  List<DailyCompletionPoint> _dailyPoints(
    List<HabitCompletion> completions,
    DateTime start,
    DateTime reference,
  ) {
    final counts = <String, int>{};
    for (final completion in completions) {
      final key = AppDateUtils.getDateKey(completion.completedOn);
      counts[key] = (counts[key] ?? 0) + 1;
    }

    final points = <DailyCompletionPoint>[];
    var cursor = start;
    while (!cursor.isAfter(reference)) {
      final label = DateFormatter.shortMonthDay(cursor);
      points.add(
        DailyCompletionPoint(
          date: cursor,
          completedCount: counts[AppDateUtils.getDateKey(cursor)] ?? 0,
          label: label,
        ),
      );
      cursor = _addCalendarDays(cursor, 1);
    }
    return points;
  }

  (List<DailyCompletionPoint>, bool) _weeklyPoints(
    List<HabitCompletion> completions,
    DateTime start,
    DateTime reference,
  ) {
    final counts = <String, int>{};
    for (final completion in completions) {
      final key = AppDateUtils.getIsoWeekKey(completion.completedOn);
      counts[key] = (counts[key] ?? 0) + 1;
    }

    final points = <DailyCompletionPoint>[];
    var week = AppDateUtils.startOfIsoWeek(start);
    final lastWeek = AppDateUtils.startOfIsoWeek(reference);
    while (!week.isAfter(lastWeek)) {
      points.add(
        DailyCompletionPoint(
          date: week,
          completedCount: counts[AppDateUtils.getIsoWeekKey(week)] ?? 0,
          label: DateFormatter.shortMonthDay(week),
        ),
      );
      week = _addCalendarDays(week, 7);
    }
    if (points.length > 52) {
      return (points.sublist(points.length - 52), true);
    }
    return (points, false);
  }

  DateTime _allTimeStart({
    required List<Habit> habits,
    required List<HabitCompletion> completions,
    required DateTime reference,
  }) {
    if (habits.isEmpty) return reference;
    var earliest = AppDateUtils.normalizeDate(habits.first.createdAt);
    for (final habit in habits.skip(1)) {
      final created = AppDateUtils.normalizeDate(habit.createdAt);
      if (created.isBefore(earliest)) earliest = created;
    }
    for (final completion in completions) {
      final date = AppDateUtils.normalizeDate(completion.completedOn);
      if (date.isBefore(earliest)) earliest = date;
    }
    return earliest.isAfter(reference) ? reference : earliest;
  }

  /// Calendar-day arithmetic safe across months, leap years and DST.
  DateTime _addCalendarDays(DateTime date, int days) {
    return DateTime(date.year, date.month, date.day + days);
  }
}
