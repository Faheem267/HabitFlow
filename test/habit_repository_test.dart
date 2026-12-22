library;

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:habitflow/core/database/app_database.dart';
import 'package:habitflow/features/habits/data/repositories/drift_habit_repository.dart';
import 'package:habitflow/features/habits/domain/models/habit_frequency.dart';
import 'package:habitflow/features/habits/domain/models/habit_input.dart';

HabitInput _input({String title = 'Morning walk'}) {
  return HabitInput(
    title: title,
    description: 'Walk after breakfast',
    frequency: HabitFrequency.daily,
    color: 0xFF2E7D66,
    iconKey: 'fitness',
  );
}

void main() {
  late AppDatabase database;
  late DriftHabitRepository repository;

  setUp(() {
    database = AppDatabase(NativeDatabase.memory());
    repository = DriftHabitRepository(database);
  });

  tearDown(() async {
    await database.close();
  });

  test('creates and retrieves a saved habit', () async {
    final id = await repository.createHabit(_input());
    final habit = await repository.getHabitById(id);

    expect(id, greaterThan(0));
    expect(habit, isNotNull);
    expect(habit!.title, 'Morning walk');
    expect(habit.description, 'Walk after breakfast');
    expect(habit.frequency, HabitFrequency.daily);
    expect(habit.iconKey, 'fitness');
  });

  test('watches habit list with newest first ordering', () async {
    final stream = repository.watchHabits();
    expect(await stream.first, isEmpty);

    final firstId = await repository.createHabit(_input(title: 'First'));
    await Future<void>.delayed(const Duration(milliseconds: 200));
    await repository.createHabit(_input(title: 'Second'));

    final habits = await stream.first;
    expect(habits.length, 2);
    expect(habits.first.title, 'Second');
    expect(habits.last.id, firstId);
  });

  test('updates a habit while preserving createdAt', () async {
    final id = await repository.createHabit(_input());
    final before = await repository.getHabitById(id);
    await Future<void>.delayed(const Duration(milliseconds: 200));

    await repository.updateHabit(
      id,
      HabitInput(
        title: 'Evening walk',
        description: null,
        frequency: HabitFrequency.weekly,
        color: 0xFF2F6FB5,
        iconKey: 'water',
      ),
    );

    final after = await repository.getHabitById(id);
    expect(after?.title, 'Evening walk');
    expect(after?.description, isNull);
    expect(after?.frequency, HabitFrequency.weekly);
    expect(after?.color, 0xFF2F6FB5);
    expect(after?.iconKey, 'water');
    expect(after?.createdAt, before?.createdAt);
    expect(
      after!.updatedAt.millisecondsSinceEpoch,
      greaterThanOrEqualTo(before!.updatedAt.millisecondsSinceEpoch),
    );
  });

  test('deletes a habit', () async {
    final id = await repository.createHabit(_input());
    await repository.deleteHabit(id);
    expect(await repository.getHabitById(id), isNull);
  });

  test('handles a nonexistent habit id', () async {
    expect(await repository.getHabitById(999), isNull);

    await expectLater(repository.deleteHabit(999), throwsA(isA<StateError>()));
    await expectLater(
      repository.updateHabit(999, _input()),
      throwsA(isA<StateError>()),
    );
  });

  test('maps frequency values using stable storage strings', () async {
    await repository.createHabit(
      HabitInput(
        title: 'Weekly review',
        description: null,
        frequency: HabitFrequency.weekly,
        color: 0xFF2E7D66,
        iconKey: 'general',
      ),
    );

    final row = await (database.select(database.habits).getSingle());
    expect(row.frequency, 'weekly');

    final habit = (await repository.watchHabits().first).single;
    expect(habit.frequency, HabitFrequency.weekly);
    expect(HabitFrequencyX.fromStorage('daily'), HabitFrequency.daily);
  });

  test('rejects invalid input', () async {
    await expectLater(
      repository.createHabit(
        HabitInput(
          title: '   ',
          description: null,
          frequency: HabitFrequency.daily,
          color: 0xFF2E7D66,
          iconKey: 'general',
        ),
      ),
      throwsA(isA<ArgumentError>()),
    );
  });
}
