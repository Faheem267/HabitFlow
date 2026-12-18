import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:habitflow/app/app.dart';
import 'package:habitflow/app/theme/app_theme.dart';
import 'package:habitflow/features/dashboard/presentation/screens/dashboard_screen.dart';

void main() {
  testWidgets('App launches and shows dashboard', (WidgetTester tester) async {
    await tester.pumpWidget(ProviderScope(child: HabitFlowApp()));
    await tester.pumpAndSettle();

    expect(find.text('HabitFlow'), findsOneWidget);
    expect(find.text("Today's Progress"), findsOneWidget);
    expect(find.text("Today's Habits"), findsOneWidget);
  });

  testWidgets('Dashboard shows empty state and add habit action', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.light,
          home: DashboardScreen(now: DateTime(2026, 12, 18, 9, 30)),
        ),
      ),
    );

    expect(find.text('HabitFlow'), findsOneWidget);
    expect(find.text('Good morning!'), findsOneWidget);
    expect(find.text('Friday, December 18, 2026'), findsOneWidget);
    expect(find.text("Today's Habits"), findsOneWidget);
    expect(find.text('No habits yet'), findsOneWidget);
    expect(
      find.text('Start building better routines by adding your first habit.'),
      findsOneWidget,
    );
    expect(find.text('Add Habit'), findsOneWidget);
    expect(find.text('0 of 0 habits'), findsOneWidget);
  });

  testWidgets('Add Habit button shows coming soon message', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.light,
          home: const Scaffold(body: DashboardScreen()),
        ),
      ),
    );

    await tester.ensureVisible(find.text('Add Habit'));
    await tester.tap(find.text('Add Habit'));
    await tester.pump();

    expect(
      find.text('Habit creation will be available in the next milestone.'),
      findsOneWidget,
    );
  });

  testWidgets('Bottom navigation switches to placeholder screens', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(ProviderScope(child: HabitFlowApp()));
    await tester.pumpAndSettle();

    expect(find.text("Today's Habits"), findsOneWidget);

    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();
    expect(find.text('History'), findsWidgets);
    expect(
      find.text('Your habit history will be available in a later milestone.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Statistics'));
    await tester.pumpAndSettle();
    expect(
      find.text('Charts and insights will be available in a later milestone.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Personalization options will be available in a later milestone.',
      ),
      findsOneWidget,
    );

    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    expect(find.text("Today's Habits"), findsOneWidget);
  });

  test('Light and dark themes build without errors', () {
    expect(() => AppTheme.light, returnsNormally);
    expect(() => AppTheme.dark, returnsNormally);

    final light = AppTheme.light;
    final dark = AppTheme.dark;

    expect(light.useMaterial3, isTrue);
    expect(dark.useMaterial3, isTrue);
    expect(light.brightness, Brightness.light);
    expect(dark.brightness, Brightness.dark);
  });
}
