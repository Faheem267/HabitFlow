library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:habitflow/app/app.dart';
import 'package:habitflow/app/theme/app_theme.dart';
import 'package:habitflow/core/utils/date_utils.dart';
import 'package:habitflow/features/dashboard/presentation/screens/dashboard_screen.dart';
import 'package:habitflow/features/habits/domain/models/habit.dart';
import 'package:habitflow/features/habits/domain/models/habit_completion.dart';
import 'package:habitflow/features/habits/domain/models/habit_frequency.dart';
import 'package:habitflow/features/habits/domain/models/habit_input.dart';
import 'package:habitflow/features/habits/domain/repositories/habit_completion_repository.dart';
import 'package:habitflow/features/habits/domain/repositories/habit_repository.dart';
import 'package:habitflow/features/habits/presentation/providers/habit_completion_providers.dart';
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

class FakeHabitCompletionRepository implements HabitCompletionRepository {
  final List<HabitCompletion> completions = [];
  final List<StreamController<List<HabitCompletion>>> _controllers = [];
  int _nextId = 1;

  void _emit() {
    final snapshot = List<HabitCompletion>.unmodifiable(completions);
    for (final controller in _controllers) {
      if (!controller.isClosed) controller.add(snapshot);
    }
  }

  Stream<List<HabitCompletion>> _watch(bool Function(HabitCompletion) filter) {
    final controller = StreamController<List<HabitCompletion>>();
    _controllers.add(controller);
    controller.onCancel = () {
      _controllers.remove(controller);
      controller.close();
    };
    controller.add(
      List<HabitCompletion>.unmodifiable(completions.where(filter)),
    );
    return controller.stream;
  }

  @override
  Stream<List<HabitCompletion>> watchCompletions() => _watch((_) => true);

  @override
  Stream<List<HabitCompletion>> watchCompletionsForHabit(int habitId) =>
      _watch((completion) => completion.habitId == habitId);

  @override
  Stream<List<HabitCompletion>> watchCompletionsForDate(DateTime date) =>
      _watch(
        (completion) =>
            AppDateUtils.isSameCalendarDay(completion.completedOn, date),
      );

  @override
  Stream<List<HabitCompletion>> watchCompletionsForDateRange(
    DateTime start,
    DateTime end,
  ) {
    final from = AppDateUtils.normalizeDate(start);
    final to = AppDateUtils.normalizeDate(end);
    return _watch((completion) {
      final date = AppDateUtils.normalizeDate(completion.completedOn);
      return !date.isBefore(from) && !date.isAfter(to);
    });
  }

  @override
  Future<void> completeHabit(int habitId, DateTime date) async {
    final day = AppDateUtils.normalizeDate(date);
    final exists = completions.any(
      (completion) =>
          completion.habitId == habitId &&
          AppDateUtils.isSameCalendarDay(completion.completedOn, day),
    );
    if (exists) return;
    completions.add(
      HabitCompletion(
        id: _nextId++,
        habitId: habitId,
        completedOn: day,
        createdAt: day,
      ),
    );
    _emit();
  }

  @override
  Future<void> undoCompletion(int habitId, DateTime date) async {
    final day = AppDateUtils.normalizeDate(date);
    completions.removeWhere(
      (completion) =>
          completion.habitId == habitId &&
          AppDateUtils.isSameCalendarDay(completion.completedOn, day),
    );
    _emit();
  }

  @override
  Future<bool> isCompleted(int habitId, DateTime date) async {
    final day = AppDateUtils.normalizeDate(date);
    return completions.any(
      (completion) =>
          completion.habitId == habitId &&
          AppDateUtils.isSameCalendarDay(completion.completedOn, day),
    );
  }

  @override
  Future<bool> isCompletedInWeek(int habitId, DateTime date) async {
    final key = AppDateUtils.getIsoWeekKey(date);
    return completions.any(
      (completion) =>
          completion.habitId == habitId &&
          AppDateUtils.getIsoWeekKey(completion.completedOn) == key,
    );
  }

  @override
  Future<void> undoCompletionInWeek(int habitId, DateTime date) async {
    final key = AppDateUtils.getIsoWeekKey(date);
    completions.removeWhere(
      (completion) =>
          completion.habitId == habitId &&
          AppDateUtils.getIsoWeekKey(completion.completedOn) == key,
    );
    _emit();
  }
}

Habit _habit({
  required int id,
  required String title,
  HabitFrequency frequency = HabitFrequency.daily,
}) {
  return Habit(
    id: id,
    title: title,
    description: null,
    frequency: frequency,
    color: 0xFF2E7D66,
    iconKey: 'fitness',
    createdAt: DateTime(2026),
    updatedAt: DateTime(2026),
  );
}

ProviderScope _pumpAppWithRepository(
  WidgetTester tester,
  HabitRepository repository, {
  HabitCompletionRepository? completionRepository,
  DateTime? now,
}) {
  return ProviderScope(
    overrides: [
      habitRepositoryProvider.overrideWithValue(repository),
      habitCompletionRepositoryProvider.overrideWithValue(
        completionRepository ?? FakeHabitCompletionRepository(),
      ),
      if (now != null) referenceDateProvider.overrideWithValue(now),
    ],
    child: HabitFlowApp(),
  );
}

void main() {
  late FakeHabitRepository repository;
  late FakeHabitCompletionRepository completionRepository;

  setUp(() {
    repository = FakeHabitRepository();
    completionRepository = FakeHabitCompletionRepository();
  });

  testWidgets('App launches and shows dashboard', (WidgetTester tester) async {
    await tester.pumpWidget(
      _pumpAppWithRepository(
        tester,
        repository,
        completionRepository: completionRepository,
      ),
    );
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
        overrides: [
          habitRepositoryProvider.overrideWithValue(repository),
          habitCompletionRepositoryProvider.overrideWithValue(
            completionRepository,
          ),
          referenceDateProvider.overrideWithValue(
            DateTime(2026, 12, 18, 9, 30),
          ),
        ],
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
    expect(find.text('0%'), findsNWidgets(2));
    expect(find.text('0 of 0 weekly habits'), findsOneWidget);
  });

  testWidgets('Add Habit form opens and validates empty title', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _pumpAppWithRepository(
        tester,
        repository,
        completionRepository: completionRepository,
      ),
    );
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
    await tester.pumpWidget(
      _pumpAppWithRepository(
        tester,
        repository,
        completionRepository: completionRepository,
      ),
    );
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
    expect(find.textContaining('of 0 weekly habits'), findsOneWidget);
    expect(find.text('Pending today'), findsOneWidget);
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

    await tester.pumpWidget(
      _pumpAppWithRepository(
        tester,
        repository,
        completionRepository: completionRepository,
      ),
    );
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

    await tester.pumpWidget(
      _pumpAppWithRepository(
        tester,
        repository,
        completionRepository: completionRepository,
      ),
    );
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

  testWidgets('Bottom navigation switches between functional screens', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _pumpAppWithRepository(
        tester,
        repository,
        completionRepository: completionRepository,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();
    expect(find.text('History'), findsWidgets);
    expect(find.text('No completion history for this date.'), findsOneWidget);

    await tester.tap(find.text('Statistics'));
    await tester.pumpAndSettle();
    expect(find.text('Statistics'), findsWidgets);
    expect(find.text('Total habits'), findsOneWidget);
    expect(find.text('Completion Overview'), findsOneWidget);

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Settings'), findsWidgets);
    expect(find.text('Theme mode'), findsOneWidget);
    expect(find.text('Week start'), findsOneWidget);

    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    expect(find.text("Today's Habits"), findsOneWidget);
  });

  testWidgets(
    'Daily habit completes and undoes with live progress and streak',
    (WidgetTester tester) async {
      final reference = DateTime(2026, 12, 24, 9, 30);
      repository = FakeHabitRepository([
        _habit(id: 1, title: 'Drink water'),
        _habit(id: 2, title: 'Read'),
        _habit(id: 3, title: 'Weekly review', frequency: HabitFrequency.weekly),
      ]);
      completionRepository.completions.add(
        HabitCompletion(
          id: 1,
          habitId: 1,
          completedOn: DateTime(2026, 12, 23),
          createdAt: DateTime(2026, 12, 23),
        ),
      );

      await tester.pumpWidget(
        _pumpAppWithRepository(
          tester,
          repository,
          completionRepository: completionRepository,
          now: reference,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Pending today'), findsNWidgets(2));
      expect(find.text('1 day streak'), findsOneWidget);
      expect(find.text('0 of 2 habits'), findsOneWidget);
      expect(find.text('0 of 1 weekly habits'), findsOneWidget);

      await tester.ensureVisible(
        find.byIcon(Icons.radio_button_unchecked).first,
      );
      await tester.tap(find.byIcon(Icons.radio_button_unchecked).first);
      await tester.pumpAndSettle();

      expect(find.text('Completed today'), findsOneWidget);
      expect(find.text('Pending today'), findsOneWidget);
      expect(find.text('2 day streak'), findsOneWidget);
      expect(find.text('1 of 2 habits'), findsOneWidget);
      expect(find.text('50%'), findsOneWidget);
      expect(find.text('0 of 1 weekly habits'), findsOneWidget);
      expect(find.text('Save Habit'), findsNothing);

      await tester.ensureVisible(find.byIcon(Icons.check_circle).first);
      await tester.tap(find.byIcon(Icons.check_circle).first);
      await tester.pumpAndSettle();

      expect(find.text('Completed today'), findsNothing);
      expect(find.text('1 day streak'), findsOneWidget);
      expect(find.text('0 of 2 habits'), findsOneWidget);
    },
  );

  testWidgets(
    'Weekly habit stays completed for the ISO week and can be undone',
    (WidgetTester tester) async {
      final reference = DateTime(2026, 12, 24, 9, 30);
      repository = FakeHabitRepository([
        _habit(id: 1, title: 'Drink water'),
        _habit(id: 2, title: 'Weekly review', frequency: HabitFrequency.weekly),
      ]);
      completionRepository.completions.add(
        HabitCompletion(
          id: 1,
          habitId: 2,
          completedOn: DateTime(2026, 12, 21),
          createdAt: DateTime(2026, 12, 21),
        ),
      );

      await tester.pumpWidget(
        _pumpAppWithRepository(
          tester,
          repository,
          completionRepository: completionRepository,
          now: reference,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Completed this week'), findsOneWidget);
      expect(find.text('Pending today'), findsOneWidget);
      expect(find.text('1 week streak'), findsOneWidget);
      expect(find.text('0 of 1 habits'), findsOneWidget);
      expect(find.text('1 of 1 weekly habits'), findsOneWidget);
      expect(find.text('100%'), findsOneWidget);

      await tester.ensureVisible(find.byIcon(Icons.check_circle));
      await tester.tap(find.byIcon(Icons.check_circle));
      await tester.pumpAndSettle();

      expect(find.text('Pending this week'), findsOneWidget);
      expect(find.text('0 of 1 weekly habits'), findsOneWidget);
      expect(completionRepository.completions, isEmpty);
    },
  );

  testWidgets('Edit action still works alongside completion controls', (
    WidgetTester tester,
  ) async {
    repository = FakeHabitRepository([_habit(id: 1, title: 'Meditate')]);

    await tester.pumpWidget(
      _pumpAppWithRepository(
        tester,
        repository,
        completionRepository: completionRepository,
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byIcon(Icons.more_vert));
    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();

    expect(find.text('Edit Habit'), findsOneWidget);
    await tester.enterText(
      find.byType(TextFormField).first,
      'Evening meditation',
    );
    await tester.ensureVisible(find.text('Save Changes'));
    await tester.tap(find.text('Save Changes'));
    await tester.pumpAndSettle();

    expect(find.text('Evening meditation'), findsOneWidget);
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
