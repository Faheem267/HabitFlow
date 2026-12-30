import 'package:flutter_test/flutter_test.dart';
import 'package:habitflow/features/habits/domain/models/habit.dart';
import 'package:habitflow/features/habits/domain/models/habit_completion.dart';
import 'package:habitflow/features/habits/domain/models/habit_frequency.dart';
import 'package:habitflow/features/statistics/domain/models/statistics_models.dart';
import 'package:habitflow/features/statistics/domain/services/habit_statistics_calculator.dart';

import 'helpers/day4_test_helpers.dart';

void main() {
  const calculator = HabitStatisticsCalculator();
  final reference = DateTime(2026, 12, 24, 14, 20);

  List<HabitCompletion> sampleCompletions() => [
    makeCompletion(1, DateTime(2026, 12, 21)),
    makeCompletion(1, DateTime(2026, 12, 22)),
    makeCompletion(1, DateTime(2026, 12, 23)),
    makeCompletion(1, DateTime(2026, 12, 24)),
    makeCompletion(2, DateTime(2026, 12, 16)),
    makeCompletion(2, DateTime(2026, 12, 22)),
    makeCompletion(3, DateTime(2026, 12, 24)),
    // Future completion must never be counted.
    makeCompletion(1, DateTime(2026, 12, 26)),
  ];

  List<Habit> sampleHabits() => [
    makeHabit(id: 1, title: 'Drink water', createdAt: DateTime(2026, 12, 21)),
    makeHabit(
      id: 2,
      title: 'Weekly review',
      frequency: HabitFrequency.weekly,
      createdAt: DateTime(2026, 12, 14),
    ),
    makeHabit(id: 3, title: 'Read', createdAt: DateTime(2026, 12, 24)),
  ];

  StatisticsSnapshot build(StatisticsDateRange range) => calculator.build(
    habits: sampleHabits(),
    completions: sampleCompletions(),
    referenceDate: reference,
    range: range,
  );

  test('overview cards use saved data only', () {
    final snapshot = build(StatisticsDateRange.last7Days);
    expect(snapshot.overview.totalHabits, 3);
    expect(snapshot.overview.totalCompletions, 7);
    expect(snapshot.overview.activeHabits, 3);
    expect(snapshot.overview.bestCurrentStreak, 4);
  });

  test('last 7 days produces 7 daily points with date labels', () {
    final summary = build(StatisticsDateRange.last7Days).rangeSummary;
    expect(summary.granularity, ChartGranularity.daily);
    expect(summary.start, DateTime(2026, 12, 18));
    expect(summary.end, DateTime(2026, 12, 24));
    expect(summary.points, hasLength(7));
    expect(summary.points.first.label, 'Dec 18');
    expect(summary.points.last.label, 'Dec 24');
    expect(summary.points.map((point) => point.completedCount), [
      0,
      0,
      0,
      1,
      2,
      1,
      2,
    ]);
    expect(summary.completions, 6);
    expect(summary.activeDays, 4);
    expect(summary.caption, 'Daily · Last 7 days');
  });

  test(
    'last 30 days produces 30 daily points and uses range-specific metrics',
    () {
      final summary = build(StatisticsDateRange.last30Days).rangeSummary;
      expect(summary.points, hasLength(30));
      expect(summary.completions, 7);
      expect(summary.activeDays, 5);
      expect(summary.caption, 'Daily · Last 30 days');
    },
  );

  test('all time uses weekly ISO buckets capped at 52 weeks', () {
    final summary = build(StatisticsDateRange.allTime).rangeSummary;
    expect(summary.granularity, ChartGranularity.weekly);
    expect(summary.points, hasLength(2));
    expect(summary.points.map((point) => point.completedCount), [1, 6]);
    expect(summary.caption, 'Weekly · All time');

    final longRange = calculator.build(
      habits: [
        makeHabit(id: 1, title: 'Old habit', createdAt: DateTime(2020, 1, 1)),
      ],
      completions: [makeCompletion(1, DateTime(2020, 1, 2))],
      referenceDate: reference,
      range: StatisticsDateRange.allTime,
    );
    expect(longRange.rangeSummary.points, hasLength(52));
    expect(longRange.rangeSummary.caption, 'Weekly · Last 52 weeks');
  });

  test('daily and weekly breakdowns never mix period rules', () {
    final breakdown = build(StatisticsDateRange.last7Days).breakdown;
    expect(breakdown.dailyTotal, 2);
    expect(breakdown.dailyCompleted, 2);
    expect(breakdown.dailyPending, 0);
    expect(breakdown.weeklyTotal, 1);
    expect(breakdown.weeklyCompleted, 1);
    expect(breakdown.weeklyPending, 0);

    final partial = calculator.build(
      habits: sampleHabits(),
      completions: sampleCompletions().where(
        (entry) => !(entry.habitId == 3 && entry.completedOn.day == 24),
      ),
      referenceDate: reference,
      range: StatisticsDateRange.last7Days,
    );
    expect(partial.breakdown.dailyCompleted, 1);
    expect(partial.breakdown.dailyPending, 1);
    // An ISO-week completion stays complete all week.
    expect(partial.breakdown.weeklyCompleted, 1);
  });

  test('per-habit streaks reuse the Day 3 calculator', () {
    final perHabit = build(StatisticsDateRange.last7Days).habitStatistics;
    expect(perHabit.first.currentStreak, 4);
    expect(perHabit.first.longestStreak, 4);
    expect(perHabit[1].currentStreak, 2);
    expect(perHabit[1].longestStreak, 2);
  });

  test(
    'daily completion rate counts eligible days from creation to reference',
    () {
      final stats = build(StatisticsDateRange.last7Days).habitStatistics.first;
      expect(stats.eligiblePeriods, 4);
      expect(stats.completedPeriods, 4);
      expect(stats.completionRate, 1.0);
      expect(stats.totalCompletions, 4);
      expect(stats.isNew, isFalse);
    },
  );

  test('weekly completion rate counts eligible ISO weeks', () {
    final stats = build(StatisticsDateRange.last7Days).habitStatistics[1];
    expect(stats.eligiblePeriods, 2);
    expect(stats.completedPeriods, 2);
    expect(stats.completionRate, 1.0);
    expect(stats.totalCompletions, 2);
  });

  test(
    'recently created habits are flagged instead of showing a misleading rate',
    () {
      final stats = build(StatisticsDateRange.last7Days).habitStatistics[2];
      expect(stats.eligiblePeriods, 1);
      expect(stats.isNew, isTrue);
      expect(stats.completionRate, 1.0);
    },
  );

  test('future completions and completions before creation are ignored', () {
    final snapshot = calculator.build(
      habits: [
        makeHabit(id: 1, title: 'Daily', createdAt: DateTime(2026, 12, 22)),
      ],
      completions: [
        makeCompletion(1, DateTime(2026, 12, 20)),
        makeCompletion(1, DateTime(2026, 12, 25)),
      ],
      referenceDate: reference,
      range: StatisticsDateRange.last30Days,
    );
    expect(snapshot.overview.totalCompletions, 0);
    expect(snapshot.habitStatistics.single.completionRate, 0.0);
    expect(snapshot.habitStatistics.single.eligiblePeriods, 3);
    expect(snapshot.rangeSummary.completions, 0);
  });

  test('zero habits and zero completions never divide by zero', () {
    final snapshot = calculator.build(
      habits: const [],
      completions: const [],
      referenceDate: reference,
      range: StatisticsDateRange.last30Days,
    );
    expect(snapshot.overview.totalHabits, 0);
    expect(snapshot.overview.totalCompletions, 0);
    expect(snapshot.overview.activeHabits, 0);
    expect(snapshot.overview.bestCurrentStreak, 0);
    expect(snapshot.breakdown.dailyTotal, 0);
    expect(snapshot.breakdown.weeklyTotal, 0);
    expect(snapshot.habitStatistics, isEmpty);
    expect(snapshot.rangeSummary.points, hasLength(30));
    expect(
      snapshot.rangeSummary.points.every((p) => p.completedCount == 0),
      isTrue,
    );
  });

  test('completion rate is clamped and handles partial daily history', () {
    final snapshot = calculator.build(
      habits: [
        makeHabit(id: 1, title: 'Daily', createdAt: DateTime(2026, 12, 21)),
      ],
      completions: [makeCompletion(1, DateTime(2026, 12, 21))],
      referenceDate: reference,
      range: StatisticsDateRange.last7Days,
    );
    expect(snapshot.habitStatistics.single.completionRate, 0.25);
    expect(snapshot.overview.activeHabits, 0);
  });
}
