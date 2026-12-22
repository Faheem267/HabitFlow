library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:habitflow/app/app.dart';
import 'package:habitflow/app/theme/app_theme.dart';
import 'package:habitflow/features/dashboard/presentation/screens/dashboard_screen.dart';
import 'package:habitflow/features/habits/domain/models/habit.dart';
import 'package:habitflow/features/habits/domain/models/habit_frequency.dart';
import 'package:habitflow/features/habits/domain/models/habit_input.dart';
import 'package:habitflow/features/habits/domain/repositories/habit_repository.dart';
import 'package:habitflow/features/habits/presentation/providers/habit_providers.dart';

class FakeHabitRepository implements HabitRepository {
  FakeHabitRepository([List<Habit> initial = const []]) {
    _habits.addAll(initial);
  }

  final List<Habit> _habits = [];
  final List<StreamController<List<Habit>>> _controllers = [];
  int _nextId = 1;

  List<Habit> get habits => List.unmodifiable(_habits);

  void _emit() {
    final snapshot = habits;
    for (final controller in _controllers) {
      if (!controller.isClosed) controller.add(snapshot);
    }
  }

  Habit _build(HabitInput input) {
    final now = DateTime(2026, 12, 22, 9);
    return Habit(
      id: _nextId++,
      title: input.normalizedTitle,
      description: input.normalizedDescription,
      frequency: input.frequency,
      color: input.color,
      iconKey: input.iconKey,
      createdAt: now,
      updatedAt: now,
    );
  }

  @override
  Stream<List<Habit>> watchHabits() {
    final controller = StreamController<List<Habit>>();
    _controllers.add(controller);
    controller.onCancel = () {
      _controllers.remove(controller);
      controller.close();
    };
    controller.add(habits);
    return controller.stream;
  }

  @override
  Future<Habit?> getHabitById(int id) async {
    return _habits.where((habit) => habit.id == id).cast<Habit?>().firstOrNull;
  }

  @override
  Future<int> createHabit(HabitInput input) async {
    final habit = _build(input);
    _habits.add(habit);
    _emit();
    return habit.id;
  }

  @override
  Future<void> updateHabit(int id, HabitInput input) async {
    final index = _habits.indexWhere((habit) => habit.id == id);
    if (index < 0) throw StateError('Habit not found.');
    final old = _habits[index];
    final updated = _build(
      input,
    ).copyWithPlaceholder(id: id, createdAt: old.createdAt);
    _habits[index] = updated;
    _emit();
  }

  @override
  Future<void> deleteHabit(int id) async {
    _habits.removeWhere((habit) => habit.id == id);
    _emit();
  }
}

extension on Habit {
  Habit copyWithPlaceholder({required int id, required DateTime createdAt}) {
    return Habit(
      id: id,
      title: title,
      description: description,
      frequency: frequency,
      color: color,
      iconKey: iconKey,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}

ProviderScope _pumpAppWithRepository(
  WidgetTester tester,
  HabitRepository repository,
) {
  return ProviderScope(
    overrides: [habitRepositoryProvider.overrideWithValue(repository)],
    child: HabitFlowApp(),
  );
}

void main() {
  late FakeHabitRepository repository;

  setUp(() {
    repository = FakeHabitRepository();
  });

  testWidgets('App launches and shows dashboard', (WidgetTester tester) async {
    await tester.pumpWidget(_pumpAppWithRepository(tester, repository));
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
        overrides: [habitRepositoryProvider.overrideWithValue(repository)],
        child: MaterialApp(
          theme: AppTheme.light,
          home: DashboardScreen(now: DateTime(2026, 12, 18, 9, 30)),
        ),
      ),
    );
    await tester.pumpAndSettle();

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

  testWidgets('Add Habit form opens and validates empty title', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_pumpAppWithRepository(tester, repository));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Add Habit'));
    await tester.tap(find.text('Add Habit'));
    await tester.pumpAndSettle();

    expect(find.text('Save Habit'), findsOneWidget);
    expect(find.text('Habit title is required.'), findsNothing);

    await tester.ensureVisible(find.text('Save Habit'));
    await tester.ensureVisible(find.text('Save Habit'));
    await tester.tap(find.text('Save Habit'));
    await tester.pumpAndSettle();

    expect(find.text('Habit title is required.'), findsOneWidget);
  });

  testWidgets('Valid form submits and dashboard displays saved habit', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_pumpAppWithRepository(tester, repository));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Add Habit'));
    await tester.tap(find.text('Add Habit'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).first, 'Drink water');
    await tester.enterText(find.byType(TextFormField).last, 'Stay hydrated');
    await tester.ensureVisible(find.text('Save Habit'));
    await tester.ensureVisible(find.text('Save Habit'));
    await tester.tap(find.text('Save Habit'));
    await tester.pumpAndSettle();

    expect(find.text('Drink water'), findsOneWidget);
    expect(find.text('Stay hydrated'), findsOneWidget);
    expect(find.text('Daily'), findsWidgets);
    expect(find.textContaining('of 1 habits'), findsOneWidget);
  });

  testWidgets('Cancel deletion preserves the habit', (
    WidgetTester tester,
  ) async {
    repository = FakeHabitRepository([
      Habit(
        id: 1,
        title: 'Meditate',
        description: null,
        frequency: HabitFrequency.daily,
        color: 0xFF2E7D66,
        iconKey: 'meditation',
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
      ),
    ]);

    await tester.pumpWidget(_pumpAppWithRepository(tester, repository));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byIcon(Icons.more_vert));
    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();

    expect(find.text('Delete habit?'), findsOneWidget);
    expect(
      find.text('Are you sure you want to delete this habit?'),
      findsOneWidget,
    );

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(find.text('Meditate'), findsOneWidget);
  });

  testWidgets('Confirm deletion removes the habit', (
    WidgetTester tester,
  ) async {
    repository = FakeHabitRepository([
      Habit(
        id: 1,
        title: 'Sleep early',
        description: null,
        frequency: HabitFrequency.daily,
        color: 0xFF2E7D66,
        iconKey: 'sleep',
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
      ),
    ]);

    await tester.pumpWidget(_pumpAppWithRepository(tester, repository));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byIcon(Icons.more_vert));
    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();

    expect(find.text('Sleep early'), findsNothing);
    expect(find.text('Habit deleted.'), findsOneWidget);
  });

  testWidgets('Bottom navigation switches to placeholder screens', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_pumpAppWithRepository(tester, repository));
    await tester.pumpAndSettle();

    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();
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
