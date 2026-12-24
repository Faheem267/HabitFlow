import '../models/habit.dart';
import '../models/habit_completion.dart';
import '../models/habit_frequency.dart';
import '../models/habit_streak.dart';
import 'habit_streak_calculator.dart';

class HabitTrackingStatus {
  const HabitTrackingStatus({required this.isCompleted, required this.streak});

  final bool isCompleted;
  final HabitStreak streak;
}

class HabitTrackingSummary {
  const HabitTrackingSummary({
    required this.statusByHabitId,
    required this.dailyCompleted,
    required this.dailyTotal,
    required this.weeklyCompleted,
    required this.weeklyTotal,
  });

  final Map<int, HabitTrackingStatus> statusByHabitId;
  final int dailyCompleted;
  final int dailyTotal;
  final int weeklyCompleted;
  final int weeklyTotal;
}

/// Combines habits and completion history into dashboard progress and statuses.
class HabitTrackingSummaryBuilder {
  const HabitTrackingSummaryBuilder(this._calculator);

  final HabitStreakCalculator _calculator;

  HabitTrackingSummary build({
    required List<Habit> habits,
    required Iterable<HabitCompletion> completions,
    required DateTime referenceDate,
  }) {
    final statusByHabitId = <int, HabitTrackingStatus>{};
    var dailyCompleted = 0;
    var dailyTotal = 0;
    var weeklyCompleted = 0;
    var weeklyTotal = 0;

    for (final habit in habits) {
      final isCompleted = _calculator.isCompletedForPeriod(
        habitId: habit.id,
        frequency: habit.frequency,
        completions: completions,
        referenceDate: referenceDate,
      );
      final streak = _calculator.calculate(
        habitId: habit.id,
        frequency: habit.frequency,
        completions: completions,
        referenceDate: referenceDate,
      );
      statusByHabitId[habit.id] = HabitTrackingStatus(
        isCompleted: isCompleted,
        streak: streak,
      );

      switch (habit.frequency) {
        case HabitFrequency.daily:
          dailyTotal++;
          if (isCompleted) dailyCompleted++;
        case HabitFrequency.weekly:
          weeklyTotal++;
          if (isCompleted) weeklyCompleted++;
      }
    }

    return HabitTrackingSummary(
      statusByHabitId: statusByHabitId,
      dailyCompleted: dailyCompleted,
      dailyTotal: dailyTotal,
      weeklyCompleted: weeklyCompleted,
      weeklyTotal: weeklyTotal,
    );
  }
}
