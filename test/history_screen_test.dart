import 'package:flutter_test/flutter_test.dart';
import 'package:habitflow/core/utils/date_utils.dart';
import 'package:habitflow/features/habits/domain/models/habit_frequency.dart';
import 'package:habitflow/features/habits/domain/services/habit_streak_calculator.dart';
import 'package:habitflow/features/history/domain/services/history_summary.dart';

import 'helpers/day4_test_helpers.dart';

Future<void> openHistory(WidgetTester tester) async {
  await tester.tap(find.text('History'));
  await tester.pumpAndSettle();
}

Finder dayCell(String monthDay, {bool selected = false, bool today = false}) {
  final suffix = '${selected ? ', selected' : ''}${today ? ', today' : ''}';
  return find.bySemanticsLabel(RegExp('$monthDay$suffix'));
}

void main() {
  final now = DateTime(2026, 12, 24, 15, 30);

  group('HistorySummaryBuilder', () {
    test('returns completed and pending habits with period rules', () {
      final habits = [
        makeHabit(id: 1, title: 'Drink water'),
        makeHabit(
          id: 2,
          title: 'Weekly review',
          frequency: HabitFrequency.weekly,
        ),
      ];
      final completions = [
        makeCompletion(1, DateTime(2026, 12, 23)),
        makeCompletion(2, DateTime(2026, 12, 21)),
      ];
      final summary = const HistorySummaryBuilder(HabitStreakCalculator())
          .build(
            habits: habits,
            completions: completions,
            selectedDate: DateTime(2026, 12, 24),
            today: now,
          );

      expect(summary.completionCount, 0);
      expect(summary.completedEntries.map((e) => e.habit.title), [
        'Weekly review',
      ]);
      expect(summary.pendingEntries.map((e) => e.habit.title), ['Drink water']);
    });

    test('excludes habits created after the selected date', () {
      final habits = [
        makeHabit(id: 1, title: 'Old habit', createdAt: DateTime(2026, 1, 1)),
        makeHabit(id: 2, title: 'New habit', createdAt: DateTime(2026, 12, 22)),
      ];
      final summary = const HistorySummaryBuilder(HabitStreakCalculator())
          .build(
            habits: habits,
            completions: const [],
            selectedDate: DateTime(2026, 12, 20),
            today: now,
          );

      expect(summary.entries.map((e) => e.habit.title), ['Old habit']);
      expect(summary.completionCount, 0);
      expect(summary.hasNoHistory, isFalse);
    });

    test(
      'future dates never show completed history even with future records',
      () {
        final summary = const HistorySummaryBuilder(HabitStreakCalculator())
            .build(
              habits: [makeHabit(id: 1, title: 'Drink water')],
              completions: [makeCompletion(1, DateTime(2026, 12, 26))],
              selectedDate: DateTime(2026, 12, 26),
              today: now,
            );

        expect(summary.completionCount, 0);
        expect(summary.entries, isEmpty);
        expect(summary.hasNoHistory, isTrue);
      },
    );
  });

  testWidgets('calendar defaults to current month and selects today', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      pumpTestApp(FakeHabitRepository(), completions: null, now: now),
    );
    await openHistory(tester);

    expect(find.text('December 2026'), findsOneWidget);
    expect(find.text('Thursday, December 24, 2026'), findsOneWidget);
    expect(
      dayCell('December 24, 2026', selected: true, today: true),
      findsOneWidget,
    );
  });

  testWidgets('previous and next month navigation handles year boundaries', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(pumpTestApp(FakeHabitRepository(), now: now));
    await openHistory(tester);

    await tester.tap(find.byTooltip('Previous month'));
    await tester.pumpAndSettle();
    expect(find.text('November 2026'), findsOneWidget);

    for (var i = 0; i < 11; i++) {
      await tester.tap(find.byTooltip('Previous month'));
      await tester.pumpAndSettle();
    }
    expect(find.text('December 2025'), findsOneWidget);

    await tester.tap(find.byTooltip('Next month'));
    await tester.pumpAndSettle();
    expect(find.text('January 2026'), findsOneWidget);
  });

  testWidgets(
    'date selection updates details and shows completion indicators',
    (WidgetTester tester) async {
      final completions = FakeHabitCompletionRepository([
        makeCompletion(1, DateTime(2026, 12, 22)),
        makeCompletion(1, DateTime(2026, 12, 23)),
      ]);
      await tester.pumpWidget(
        pumpTestApp(
          FakeHabitRepository([
            makeHabit(id: 1, title: 'Drink water'),
            makeHabit(
              id: 2,
              title: 'Weekly review',
              frequency: HabitFrequency.weekly,
            ),
          ]),
          completions: completions,
          now: now,
        ),
      );
      await openHistory(tester);

      expect(dayCell('December 22, 2026', selected: false), findsOneWidget);
      expect(
        find.bySemanticsLabel(RegExp(r'December 22, 2026.*1 completions')),
        findsOneWidget,
      );

      await tester.tap(find.bySemanticsLabel(RegExp('December 23, 2026')));
      await tester.pumpAndSettle();

      expect(find.text('Wednesday, December 23, 2026'), findsOneWidget);
      expect(find.text('1 completion recorded'), findsOneWidget);
      expect(find.text('Completed habits (1)'), findsOneWidget);
      expect(find.text('Incomplete habits (1)'), findsOneWidget);
      expect(find.text('Drink water'), findsOneWidget);
      expect(find.text('Daily'), findsOneWidget);
      expect(find.text('Weekly'), findsOneWidget);
      expect(find.text('Completed'), findsOneWidget);
      expect(find.text('Pending'), findsOneWidget);
      expect(completions.rangeQueries, isNotEmpty);
      expect(completions.rangeQueries.first, (
        DateTime(2026, 12, 1),
        DateTime(2026, 12, 31),
      ));
    },
  );

  testWidgets('empty state is shown when no completions exist for the date', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      pumpTestApp(
        FakeHabitRepository([makeHabit(id: 1, title: 'Read')]),
        now: now,
      ),
    );
    await openHistory(tester);

    expect(find.text('No completion history for this date.'), findsOneWidget);
    expect(find.text('Incomplete habits (1)'), findsOneWidget);
  });

  testWidgets('future dates have no dot indicator and no completed details', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      pumpTestApp(
        FakeHabitRepository([makeHabit(id: 1, title: 'Read')]),
        completions: FakeHabitCompletionRepository([
          makeCompletion(1, DateTime(2026, 12, 26)),
        ]),
        now: now,
      ),
    );
    await openHistory(tester);

    expect(
      find.bySemanticsLabel(RegExp(r'December 26, 2026.*completions')),
      findsNothing,
    );

    await tester.tap(find.bySemanticsLabel(RegExp('December 26, 2026')));
    await tester.pumpAndSettle();

    expect(find.text('Saturday, December 26, 2026'), findsOneWidget);
    expect(find.text('No completion history for this date.'), findsOneWidget);
    expect(find.text('Completed'), findsNothing);
  });

  testWidgets('month navigation keeps selected date details accurate', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      pumpTestApp(
        FakeHabitRepository([makeHabit(id: 1, title: 'Read')]),
        completions: FakeHabitCompletionRepository([
          makeCompletion(1, DateTime(2026, 12, 23)),
        ]),
        now: now,
      ),
    );
    await openHistory(tester);
    await tester.tap(find.bySemanticsLabel(RegExp('December 23, 2026')));
    await tester.pumpAndSettle();
    expect(find.text('1 completion recorded'), findsOneWidget);

    await tester.tap(find.byTooltip('Previous month'));
    await tester.pumpAndSettle();

    expect(find.text('November 2026'), findsOneWidget);
    expect(find.text('Wednesday, December 23, 2026'), findsOneWidget);
    expect(find.text('1 completion recorded'), findsOneWidget);
  });

  test('date range helper is inclusive and timezone safe', () {
    final start = AppDateUtils.normalizeDate(DateTime(2026, 12, 1, 23, 59));
    final end = AppDateUtils.normalizeDate(DateTime(2026, 12, 31, 0, 1));
    expect(AppDateUtils.daysInclusive(start, end), 31);
    expect(
      AppDateUtils.monthStartOffset(DateTime(2026, 1, 15), -1),
      DateTime(2025, 12, 1),
    );
    expect(
      AppDateUtils.endOfMonth(DateTime(2024, 2, 5)),
      DateTime(2024, 2, 29),
    );
  });
}
