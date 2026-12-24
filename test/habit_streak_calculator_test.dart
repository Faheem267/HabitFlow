library;

import 'package:flutter_test/flutter_test.dart';

import 'package:habitflow/features/habits/domain/models/habit_completion.dart';
import 'package:habitflow/features/habits/domain/models/habit_frequency.dart';
import 'package:habitflow/features/habits/domain/models/habit_streak.dart';
import 'package:habitflow/features/habits/domain/services/habit_streak_calculator.dart';

HabitCompletion _done(int habitId, DateTime date, {int id = 1}) {
  return HabitCompletion(
    id: id,
    habitId: habitId,
    completedOn: date,
    createdAt: date,
  );
}

void main() {
  const calculator = HabitStreakCalculator();
  const habitId = 7;
  final reference = DateTime(2026, 12, 24, 15, 30); // Thursday

  HabitStreak daily(List<DateTime> dates, {DateTime? ref}) {
    return calculator.calculate(
      habitId: habitId,
      frequency: HabitFrequency.daily,
      completions: [
        for (var i = 0; i < dates.length; i++)
          _done(habitId, dates[i], id: i + 1),
      ],
      referenceDate: ref ?? reference,
    );
  }

  HabitStreak weekly(List<DateTime> dates, {DateTime? ref}) {
    return calculator.calculate(
      habitId: habitId,
      frequency: HabitFrequency.weekly,
      completions: [
        for (var i = 0; i < dates.length; i++)
          _done(habitId, dates[i], id: i + 1),
      ],
      referenceDate: ref ?? reference,
    );
  }

  group('daily streaks', () {
    test('first completion today', () {
      final streak = daily([DateTime(2026, 12, 24)]);
      expect(streak.currentStreak, 1);
      expect(streak.longestStreak, 1);
    });

    test('consecutive daily completions', () {
      final streak = daily([
        DateTime(2026, 12, 22),
        DateTime(2026, 12, 23),
        DateTime(2026, 12, 24),
      ]);
      expect(streak.currentStreak, 3);
      expect(streak.longestStreak, 3);
    });

    test('completion yesterday but not today keeps current streak active', () {
      final streak = daily([DateTime(2026, 12, 22), DateTime(2026, 12, 23)]);
      expect(streak.currentStreak, 2);
      expect(streak.longestStreak, 2);
    });

    test('missing yesterday and today sets current streak to zero', () {
      final streak = daily([DateTime(2026, 12, 20), DateTime(2026, 12, 21)]);
      expect(streak.currentStreak, 0);
      expect(streak.longestStreak, 2);
    });

    test('missing one day breaks the streak and keeps longest streak', () {
      final streak = daily([
        DateTime(2026, 12, 18),
        DateTime(2026, 12, 19),
        DateTime(2026, 12, 20),
        // 12-21 missing
        DateTime(2026, 12, 22),
        DateTime(2026, 12, 23),
      ]);
      expect(streak.currentStreak, 2);
      expect(streak.longestStreak, 3);
    });

    test('longest streak can be greater than current streak', () {
      final streak = daily([
        DateTime(2026, 12, 10),
        DateTime(2026, 12, 11),
        DateTime(2026, 12, 12),
        DateTime(2026, 12, 13),
        DateTime(2026, 12, 23),
        DateTime(2026, 12, 24),
      ]);
      expect(streak.currentStreak, 2);
      expect(streak.longestStreak, 4);
    });

    test('duplicate completion records do not increase streaks', () {
      final streak = daily([
        DateTime(2026, 12, 23, 8),
        DateTime(2026, 12, 23, 21),
        DateTime(2026, 12, 24, 7),
        DateTime(2026, 12, 24, 20),
      ]);
      expect(streak.currentStreak, 2);
      expect(streak.longestStreak, 2);
    });

    test('future completion dates are ignored', () {
      final streak = daily([
        DateTime(2026, 12, 23),
        DateTime(2026, 12, 25),
        DateTime(2026, 12, 26),
        DateTime(2027, 1, 5),
      ]);
      expect(streak.currentStreak, 1);
      expect(streak.longestStreak, 1);
    });

    test('handles leap year dates', () {
      final streak = daily([
        DateTime(2024, 2, 28),
        DateTime(2024, 2, 29),
        DateTime(2024, 3, 1),
      ], ref: DateTime(2024, 3, 1));
      expect(streak.currentStreak, 3);
      expect(streak.longestStreak, 3);
    });

    test('handles year boundary', () {
      final streak = daily([
        DateTime(2026, 12, 31),
        DateTime(2027, 1, 1),
      ], ref: DateTime(2027, 1, 1));
      expect(streak.currentStreak, 2);
      expect(streak.longestStreak, 2);
    });
  });

  group('weekly streaks', () {
    test('first completion in current ISO week', () {
      final streak = weekly([DateTime(2026, 12, 21)]);
      expect(streak.currentStreak, 1);
      expect(streak.longestStreak, 1);
    });

    test('multiple dates in one ISO week count as one week', () {
      final streak = weekly([
        DateTime(2026, 12, 21),
        DateTime(2026, 12, 23),
        DateTime(2026, 12, 24),
      ]);
      expect(streak.currentStreak, 1);
      expect(streak.longestStreak, 1);
    });

    test('consecutive ISO weeks', () {
      final streak = weekly([
        DateTime(2026, 12, 7),
        DateTime(2026, 12, 14),
        DateTime(2026, 12, 21),
      ]);
      expect(streak.currentStreak, 3);
      expect(streak.longestStreak, 3);
    });

    test(
      'completed previous week but not current week keeps streak active',
      () {
        final streak = weekly([DateTime(2026, 12, 7), DateTime(2026, 12, 14)]);
        expect(streak.currentStreak, 2);
        expect(streak.longestStreak, 2);
      },
    );

    test('missing a week breaks the streak', () {
      final streak = weekly([
        DateTime(2026, 11, 30),
        // 2026-W50 missing
        DateTime(2026, 12, 14),
        DateTime(2026, 12, 21),
      ]);
      expect(streak.currentStreak, 2);
      expect(streak.longestStreak, 2);
    });

    test('longest streak can be greater than current streak', () {
      final streak = weekly([
        DateTime(2026, 10, 5),
        DateTime(2026, 10, 12),
        DateTime(2026, 10, 19),
        DateTime(2026, 10, 26),
        DateTime(2026, 12, 14),
      ]);
      expect(streak.currentStreak, 1);
      expect(streak.longestStreak, 4);
    });

    test('handles ISO year boundary', () {
      final streak = weekly([
        DateTime(2026, 12, 28),
        DateTime(2027, 1, 4),
      ], ref: DateTime(2027, 1, 6));
      expect(streak.currentStreak, 2);
      expect(streak.longestStreak, 2);
    });

    test('future weeks are ignored', () {
      final streak = weekly([
        DateTime(2026, 12, 21),
        DateTime(2026, 12, 28),
        DateTime(2027, 1, 4),
      ]);
      expect(streak.currentStreak, 1);
      expect(streak.longestStreak, 1);
    });
  });

  group('period completion status', () {
    test('daily status only matches the reference calendar day', () {
      final completions = [_done(habitId, DateTime(2026, 12, 23, 22))];
      expect(
        calculator.isCompletedForPeriod(
          habitId: habitId,
          frequency: HabitFrequency.daily,
          completions: completions,
          referenceDate: reference,
        ),
        isFalse,
      );
      expect(
        calculator.isCompletedForPeriod(
          habitId: habitId,
          frequency: HabitFrequency.daily,
          completions: completions,
          referenceDate: DateTime(2026, 12, 23, 8),
        ),
        isTrue,
      );
    });

    test(
      'weekly status matches any day in the ISO week up to reference date',
      () {
        final completions = [_done(habitId, DateTime(2026, 12, 21))];
        expect(
          calculator.isCompletedForPeriod(
            habitId: habitId,
            frequency: HabitFrequency.weekly,
            completions: completions,
            referenceDate: reference,
          ),
          isTrue,
        );
        expect(
          calculator.isCompletedForPeriod(
            habitId: habitId,
            frequency: HabitFrequency.weekly,
            completions: completions,
            referenceDate: DateTime(2026, 12, 28),
          ),
          isFalse,
        );
      },
    );

    test('completions of other habits are ignored', () {
      final completions = [_done(99, DateTime(2026, 12, 24))];
      expect(
        calculator.isCompletedForPeriod(
          habitId: habitId,
          frequency: HabitFrequency.daily,
          completions: completions,
          referenceDate: reference,
        ),
        isFalse,
      );
      expect(daily([DateTime(2026, 12, 24)]).currentStreak, 1);
    });
  });
}
