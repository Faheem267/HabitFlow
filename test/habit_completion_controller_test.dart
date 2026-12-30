library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:habitflow/core/utils/date_utils.dart';
import 'package:habitflow/features/habits/domain/models/habit.dart';
import 'package:habitflow/features/habits/domain/models/habit_completion.dart';
import 'package:habitflow/features/habits/domain/models/habit_frequency.dart';
import 'package:habitflow/features/habits/domain/repositories/habit_completion_repository.dart';
import 'package:habitflow/features/habits/domain/repositories/habit_repository.dart';
import 'package:habitflow/features/habits/presentation/providers/habit_completion_controller.dart';
import 'package:habitflow/features/habits/presentation/providers/habit_completion_providers.dart';
import 'package:habitflow/features/habits/presentation/providers/habit_providers.dart';

class FakeHabitRepository implements HabitRepository {
  final List<Habit> habits = [];

  @override
  Stream<List<Habit>> watchHabits() => Stream.value(List.unmodifiable(habits));

  @override
  Future<Habit?> getHabitById(int id) async =>
      habits.where((habit) => habit.id == id).cast<Habit?>().firstOrNull;

  @override
  Future<int> createHabit(input) async => throw UnimplementedError();

  @override
  Future<void> updateHabit(int id, input) async => throw UnimplementedError();

  @override
  Future<void> deleteHabit(int id) async => throw UnimplementedError();
}

class FakeHabitCompletionRepository implements HabitCompletionRepository {
  final List<HabitCompletion> completions = [];
  final List<StreamController<List<HabitCompletion>>> controllers = [];
  Object? failure;
  bool slow = false;
  int _nextId = 1;

  void _emit() {
    final snapshot = List<HabitCompletion>.unmodifiable(completions);
    for (final controller in controllers) {
      if (!controller.isClosed) controller.add(snapshot);
    }
  }

  Stream<List<HabitCompletion>> _watch(bool Function(HabitCompletion) filter) {
    final controller = StreamController<List<HabitCompletion>>();
    controllers.add(controller);
    controller.onCancel = () {
      controllers.remove(controller);
      controller.close();
    };
    controller.add(
      List<HabitCompletion>.unmodifiable(completions.where(filter)),
    );
    return controller.stream;
  }

  Future<void> _guard() async {
    if (slow) await Future<void>.delayed(const Duration(milliseconds: 150));
    if (failure != null) throw failure!;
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
    await _guard();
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
    await _guard();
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
    await _guard();
    final key = AppDateUtils.getIsoWeekKey(date);
    completions.removeWhere(
      (completion) =>
          completion.habitId == habitId &&
          AppDateUtils.getIsoWeekKey(completion.completedOn) == key,
    );
    _emit();
  }
}

void main() {
  late ProviderContainer container;
  late FakeHabitRepository habits;
  late FakeHabitCompletionRepository completions;
  final reference = DateTime(2026, 12, 24, 14);

  Habit buildHabit({
    int id = 1,
    HabitFrequency frequency = HabitFrequency.daily,
  }) {
    return Habit(
      id: id,
      title: 'Test habit',
      description: null,
      frequency: frequency,
      color: 0xFF2E7D66,
      iconKey: 'fitness',
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
    );
  }

  setUp(() {
    habits = FakeHabitRepository();
    completions = FakeHabitCompletionRepository();
    container = ProviderContainer(
      overrides: [
        habitRepositoryProvider.overrideWithValue(habits),
        habitCompletionRepositoryProvider.overrideWithValue(completions),
        referenceDateProvider.overrideWithValue(reference),
      ],
    );
  });

  tearDown(() {
    container.dispose();
  });

  test('completes and undoes a daily habit', () async {
    habits.habits.add(buildHabit());
    final controller = container.read(
      habitCompletionControllerProvider.notifier,
    );

    expect(await controller.toggleCompletion(1, date: reference), isTrue);
    expect(completions.completions, hasLength(1));
    expect(completions.completions.single.completedOn, DateTime(2026, 12, 24));

    expect(await controller.toggleCompletion(1, date: reference), isTrue);
    expect(completions.completions, isEmpty);
  });

  test('completes and undoes a weekly habit once per ISO week', () async {
    habits.habits.add(buildHabit(frequency: HabitFrequency.weekly));
    final controller = container.read(
      habitCompletionControllerProvider.notifier,
    );

    expect(
      await controller.toggleCompletion(1, date: DateTime(2026, 12, 21)),
      isTrue,
    );
    expect(completions.completions, hasLength(1));

    // Toggling later in the same week undoes the week's completion.
    expect(
      await controller.toggleCompletion(1, date: DateTime(2026, 12, 24)),
      isTrue,
    );
    expect(completions.completions, isEmpty);

    // Completing again in the same week works once.
    expect(
      await controller.toggleCompletion(1, date: DateTime(2026, 12, 24)),
      isTrue,
    );
    expect(completions.completions, hasLength(1));
    expect(completions.completions.single.completedOn, DateTime(2026, 12, 24));
  });

  test('prevents rapid repeated taps while saving', () async {
    habits.habits.add(buildHabit());
    completions.slow = true;
    final controller = container.read(
      habitCompletionControllerProvider.notifier,
    );

    final first = controller.toggleCompletion(1, date: reference);
    final duplicate = controller.toggleCompletion(1, date: reference);
    await Future.wait([first, duplicate]);

    expect(completions.completions, hasLength(1));
    expect(
      container.read(habitCompletionControllerProvider).isSavingHabit(1),
      isFalse,
    );
  });

  test('rejects future dates', () async {
    habits.habits.add(buildHabit());
    final controller = container.read(
      habitCompletionControllerProvider.notifier,
    );

    final success = await controller.toggleCompletion(
      1,
      date: DateTime(2026, 12, 25),
    );

    expect(success, isFalse);
    expect(completions.completions, isEmpty);
    expect(
      container.read(habitCompletionControllerProvider).errorMessage,
      'Future dates cannot be completed.',
    );
  });

  test('handles a missing habit', () async {
    final controller = container.read(
      habitCompletionControllerProvider.notifier,
    );

    final success = await controller.toggleCompletion(99, date: reference);

    expect(success, isFalse);
    expect(
      container.read(habitCompletionControllerProvider).errorMessage,
      'This habit no longer exists.',
    );
  });

  test('exposes repository failures without swallowing them', () async {
    habits.habits.add(buildHabit());
    completions.failure = StateError('Database unavailable.');
    final controller = container.read(
      habitCompletionControllerProvider.notifier,
    );

    final success = await controller.toggleCompletion(1, date: reference);

    expect(success, isFalse);
    expect(
      container.read(habitCompletionControllerProvider).errorMessage,
      'Database unavailable.',
    );
    expect(container.read(habitCompletionControllerProvider).isSaving, isFalse);
  });
}
