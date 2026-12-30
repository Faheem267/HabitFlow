enum StatisticsDateRange { last7Days, last30Days, allTime }

extension StatisticsDateRangeX on StatisticsDateRange {
  String get label {
    switch (this) {
      case StatisticsDateRange.last7Days:
        return 'Last 7 days';
      case StatisticsDateRange.last30Days:
        return 'Last 30 days';
      case StatisticsDateRange.allTime:
        return 'All time';
    }
  }
}

enum ChartGranularity { daily, weekly }

class DailyCompletionPoint {
  const DailyCompletionPoint({
    required this.date,
    required this.completedCount,
    required this.label,
  });

  final DateTime date;
  final int completedCount;
  final String label;
}

class HabitStatistics {
  const HabitStatistics({
    required this.habitId,
    required this.totalCompletions,
    required this.currentStreak,
    required this.longestStreak,
    required this.completionRate,
    required this.eligiblePeriods,
    required this.completedPeriods,
  });

  final int habitId;
  final int totalCompletions;
  final int currentStreak;
  final int longestStreak;

  /// Fraction of eligible periods completed, between 0 and 1.
  final double completionRate;
  final int eligiblePeriods;
  final int completedPeriods;

  /// Newly created habits have too few eligible periods for a meaningful rate.
  bool get isNew => eligiblePeriods < 2;
}

class StatisticsOverview {
  const StatisticsOverview({
    required this.totalHabits,
    required this.totalCompletions,
    required this.activeHabits,
    required this.bestCurrentStreak,
  });

  final int totalHabits;
  final int totalCompletions;
  final int activeHabits;
  final int bestCurrentStreak;
}

class CompletionBreakdown {
  const CompletionBreakdown({
    required this.dailyCompleted,
    required this.dailyTotal,
    required this.weeklyCompleted,
    required this.weeklyTotal,
  });

  final int dailyCompleted;
  final int dailyTotal;
  final int weeklyCompleted;
  final int weeklyTotal;

  int get dailyPending => dailyTotal - dailyCompleted;
  int get weeklyPending => weeklyTotal - weeklyCompleted;
}

class RangeSummary {
  const RangeSummary({
    required this.range,
    required this.start,
    required this.end,
    required this.completions,
    required this.activeDays,
    required this.points,
    required this.granularity,
    required this.caption,
  });

  final StatisticsDateRange range;
  final DateTime start;
  final DateTime end;
  final int completions;
  final int activeDays;
  final List<DailyCompletionPoint> points;
  final ChartGranularity granularity;
  final String caption;
}

class StatisticsSnapshot {
  const StatisticsSnapshot({
    required this.overview,
    required this.breakdown,
    required this.rangeSummary,
    required this.habitStatistics,
  });

  final StatisticsOverview overview;
  final CompletionBreakdown breakdown;
  final RangeSummary rangeSummary;
  final List<HabitStatistics> habitStatistics;
}
