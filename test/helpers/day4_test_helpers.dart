import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:habitflow/app/app.dart';
import 'package:habitflow/core/utils/date_utils.dart';
import 'package:habitflow/features/habits/domain/models/habit.dart';
import 'package:habitflow/features/habits/domain/models/habit_completion.dart';
import 'package:habitflow/features/habits/domain/models/habit_frequency.dart';
import 'package:habitflow/features/habits/domain/models/habit_input.dart';
import 'package:habitflow/features/habits/domain/repositories/habit_completion_repository.dart';
import 'package:habitflow/features/habits/domain/repositories/habit_repository.dart';
import 'package:habitflow/features/habits/presentation/providers/habit_completion_providers.dart';
import 'package:habitflow/features/habits/presentation/providers/habit_providers.dart';
import 'package:habitflow/features/settings/data/repositories/settings_repository.dart';
import 'package:habitflow/features/settings/presentation/providers/settings_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

Habit makeHabit({
  required int id,
  required String title,
  HabitFrequency frequency = HabitFrequency.daily,
  DateTime? createdAt,
  String iconKey = 'fitness',
}) {
  final created = createdAt ?? DateTime(2026, 1, 1);
  return Habit(
    id: id,
    title: title,
    description: null,
    frequency: frequency,
    color: 0xFF2E7D66,
    iconKey: iconKey,
    createdAt: created,
    updatedAt: created,
  );
}

HabitCompletion makeCompletion(int habitId, DateTime date, {int? id}) {
  return HabitCompletion(
    id: id ?? habitId * 10000 + date.day,
    habitId: habitId,
    completedOn: date,
    createdAt: date,
  );
}

class FakeHabitRepository implements HabitRepository {
  FakeHabitRepository([List<Habit> initial = const []]) {
    _habits.addAll(initial);
  }

  final List<Habit> _habits = [];
  final List<StreamController<List<Habit>>> _controllers = [];
  int _nextId = 100;

  List<Habit> get habits => List.unmodifiable(_habits);

  void _emit() {
    final snapshot = habits;
    for (final controller in _controllers) {
      if (!controller.isClosed) controller.add(snapshot);
    }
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
  Future<Habit?> getHabitById(int id) async =>
      _habits.where((habit) => habit.id == id).cast<Habit?>().firstOrNull;

  @override
  Future<int> createHabit(HabitInput input) async {
    final now = DateTime(2026, 12, 24);
    final habit = Habit(
      id: _nextId++,
      title: input.normalizedTitle,
      description: input.normalizedDescription,
      frequency: input.frequency,
      color: input.color,
      iconKey: input.iconKey,
      createdAt: now,
      updatedAt: now,
    );
    _habits.add(habit);
    _emit();
    return habit.id;
  }

  @override
  Future<void> updateHabit(int id, HabitInput input) async =>
      throw UnimplementedError();

  @override
  Future<void> deleteHabit(int id) async => throw UnimplementedError();
}

class FakeHabitCompletionRepository implements HabitCompletionRepository {
  FakeHabitCompletionRepository([List<HabitCompletion> initial = const []]) {
    completions.addAll(initial);
  }

  final List<HabitCompletion> completions = [];
  final List<StreamController<List<HabitCompletion>>> _controllers = [];
  final List<(DateTime, DateTime)> rangeQueries = [];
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
    rangeQueries.add((
      AppDateUtils.normalizeDate(start),
      AppDateUtils.normalizeDate(end),
    ));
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
    completions.removeWhere(
      (completion) =>
          completion.habitId == habitId &&
          AppDateUtils.isSameCalendarDay(completion.completedOn, date),
    );
    _emit();
  }

  @override
  Future<bool> isCompleted(int habitId, DateTime date) async => completions.any(
    (completion) =>
        completion.habitId == habitId &&
        AppDateUtils.isSameCalendarDay(completion.completedOn, date),
  );

  @override
  Future<bool> isCompletedInWeek(int habitId, DateTime date) async =>
      completions.any(
        (completion) =>
            completion.habitId == habitId &&
            AppDateUtils.getIsoWeekKey(completion.completedOn) ==
                AppDateUtils.getIsoWeekKey(date),
      );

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

Future<SharedPreferences> mockPreferences([
  Map<String, Object> initial = const {},
]) async {
  SharedPreferences.setMockInitialValues(initial);
  return SharedPreferences.getInstance();
}

ProviderScope pumpTestApp(
  FakeHabitRepository habits, {
  FakeHabitCompletionRepository? completions,
  SharedPreferences? preferences,
  SettingsRepository? settingsRepository,
  DateTime? now,
}) {
  return ProviderScope(
    overrides: [
      habitRepositoryProvider.overrideWithValue(habits),
      habitCompletionRepositoryProvider.overrideWithValue(
        completions ?? FakeHabitCompletionRepository(),
      ),
      if (preferences != null)
        sharedPreferencesProvider.overrideWithValue(preferences),
      if (settingsRepository != null)
        settingsRepositoryProvider.overrideWithValue(settingsRepository),
      if (now != null) referenceDateProvider.overrideWithValue(now),
    ],
    child: HabitFlowApp(),
  );
}
