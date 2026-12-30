import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habitflow/features/habits/domain/models/habit_frequency.dart';

import 'helpers/day4_test_helpers.dart';

Future<void> openTab(WidgetTester tester, String label) async {
  await tester.tap(
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label)),
  );
  await tester.pumpAndSettle();
}

void main() {
  final now = DateTime(2026, 12, 24, 14, 20);

  testWidgets(
    'statistics screen shows overview, breakdown and habit insights',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        pumpTestApp(
          FakeHabitRepository([
            makeHabit(
              id: 1,
              title: 'Drink water',
              createdAt: DateTime(2026, 12, 21),
            ),
            makeHabit(
              id: 2,
              title: 'Weekly review',
              frequency: HabitFrequency.weekly,
              createdAt: DateTime(2026, 12, 14),
            ),
            makeHabit(id: 3, title: 'Read', createdAt: DateTime(2026, 12, 24)),
          ]),
          completions: FakeHabitCompletionRepository([
            makeCompletion(1, DateTime(2026, 12, 21)),
            makeCompletion(1, DateTime(2026, 12, 22)),
            makeCompletion(1, DateTime(2026, 12, 23)),
            makeCompletion(1, DateTime(2026, 12, 24)),
            makeCompletion(2, DateTime(2026, 12, 16)),
            makeCompletion(2, DateTime(2026, 12, 22)),
            makeCompletion(3, DateTime(2026, 12, 24)),
            makeCompletion(1, DateTime(2026, 12, 26)),
          ]),
          now: now,
        ),
      );
      await openTab(tester, 'Statistics');

      expect(find.text('Total habits'), findsOneWidget);
      expect(find.text('Total completions'), findsOneWidget);
      expect(find.text('Active habits'), findsOneWidget);
      expect(find.text('Best current streak'), findsOneWidget);
      expect(find.text('Completion Overview'), findsOneWidget);
      expect(find.text('Daily · Last 7 days'), findsOneWidget);
      expect(find.text('6 completions · 4 active days'), findsOneWidget);
      expect(find.text('Daily habits'), findsOneWidget);
      expect(find.text('Weekly habits'), findsOneWidget);
      expect(find.text('2 of 2 completed'), findsOneWidget);
      expect(find.text('1 of 1 completed'), findsOneWidget);
      expect(find.text('Habit Performance'), findsOneWidget);
      expect(find.text('4 current streak'), findsOneWidget);
      expect(find.text('2 longest streak'), findsOneWidget);
      expect(find.text('4 completions'), findsOneWidget);
      expect(find.text('New'), findsOneWidget);
    },
  );

  testWidgets('range selector updates chart title and metrics', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      pumpTestApp(
        FakeHabitRepository([
          makeHabit(
            id: 1,
            title: 'Drink water',
            createdAt: DateTime(2026, 1, 1),
          ),
        ]),
        completions: FakeHabitCompletionRepository([
          makeCompletion(1, DateTime(2026, 12, 20)),
          makeCompletion(1, DateTime(2026, 12, 24)),
        ]),
        now: now,
      ),
    );
    await openTab(tester, 'Statistics');
    expect(find.text('Daily · Last 7 days'), findsOneWidget);
    expect(find.text('2 completions · 2 active days'), findsOneWidget);

    await tester.tap(find.text('Last 30 days'));
    await tester.pumpAndSettle();
    expect(find.text('Daily · Last 30 days'), findsOneWidget);

    await tester.tap(find.text('All time'));
    await tester.pumpAndSettle();
    expect(find.text('Weekly · All time'), findsOneWidget);

    await tester.tap(find.text('Last 7 days'));
    await tester.pumpAndSettle();
    expect(find.text('Daily · Last 7 days'), findsOneWidget);
  });

  testWidgets('empty state is shown when there are no completions', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(pumpTestApp(FakeHabitRepository(), now: now));
    await openTab(tester, 'Statistics');

    expect(find.text('No completions in this range yet.'), findsOneWidget);
    expect(
      find.text('Add a habit to see performance insights.'),
      findsOneWidget,
    );
    expect(find.text('0 of 0 completed'), findsNWidgets(2));
  });
}
