library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:habitflow/features/habits/domain/models/habit.dart';
import 'package:habitflow/features/habits/domain/models/habit_frequency.dart';
import 'package:habitflow/features/habits/domain/models/habit_input.dart';
import 'package:habitflow/features/habits/domain/repositories/habit_repository.dart';
import 'package:habitflow/features/habits/presentation/providers/habit_controller.dart';
import 'package:habitflow/features/habits/presentation/providers/habit_providers.dart';

const _input = HabitInput(
  title: 'Read',
  description: null,
  frequency: HabitFrequency.daily,
  color: 0xFF2E7D66,
  iconKey: 'reading',
);

class FakeHabitRepository implements HabitRepository {
  final List<Habit> habits = [];
  int createCalls = 0;
  int updateCalls = 0;
  int deleteCalls = 0;
  Object? failure;
  bool slow = false;

  @override
  Stream<List<Habit>> watchHabits() => Stream.value(List.unmodifiable(habits));

  @override
  Future<Habit?> getHabitById(int id) async {
    return habits.where((habit) => habit.id == id).cast<Habit?>().firstOrNull;
  }

  @override
  Future<int> createHabit(HabitInput input) async {
    createCalls++;
    if (slow) await Future<void>.delayed(const Duration(milliseconds: 200));
    if (failure != null) throw failure!;
    final id = habits.length + 1;
    habits.add(
      Habit(
        id: id,
        title: input.normalizedTitle,
        description: input.normalizedDescription,
        frequency: input.frequency,
        color: input.color,
        iconKey: input.iconKey,
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
      ),
    );
    return id;
  }

  @override
  Future<void> updateHabit(int id, HabitInput input) async {
    updateCalls++;
    if (slow) await Future<void>.delayed(const Duration(milliseconds: 200));
    if (failure != null) throw failure!;
    final index = habits.indexWhere((habit) => habit.id == id);
    if (index == -1) throw StateError('Habit not found.');
    habits[index] = Habit(
      id: id,
      title: input.normalizedTitle,
      description: input.normalizedDescription,
      frequency: input.frequency,
      color: input.color,
      iconKey: input.iconKey,
      createdAt: habits[index].createdAt,
      updatedAt: DateTime(2026, 1, 2),
    );
  }

  @override
  Future<void> deleteHabit(int id) async {
    deleteCalls++;
    if (slow) await Future<void>.delayed(const Duration(milliseconds: 200));
    if (failure != null) throw failure!;
    habits.removeWhere((habit) => habit.id == id);
  }
}

void main() {
  late ProviderContainer container;
  late FakeHabitRepository repository;

  setUp(() {
    repository = FakeHabitRepository();
    container = ProviderContainer(
      overrides: [habitRepositoryProvider.overrideWithValue(repository)],
    );
  });

  tearDown(() {
    container.dispose();
  });

  test('creates a habit successfully', () async {
    final id = await container
        .read(habitControllerProvider.notifier)
        .createHabit(_input);

    expect(id, 1);
    expect(repository.createCalls, 1);
    expect(container.read(habitControllerProvider).isSaving, isFalse);
  });

  test('updates a habit successfully', () async {
    await container.read(habitControllerProvider.notifier).createHabit(_input);
    final success = await container
        .read(habitControllerProvider.notifier)
        .updateHabit(
          1,
          const HabitInput(
            title: 'Read more',
            description: null,
            frequency: HabitFrequency.weekly,
            color: 0xFF2E7D66,
            iconKey: 'reading',
          ),
        );

    expect(success, isTrue);
    expect(repository.updateCalls, 1);
    expect(repository.habits.single.title, 'Read more');
  });

  test('deletes a habit successfully', () async {
    await container.read(habitControllerProvider.notifier).createHabit(_input);
    final success = await container
        .read(habitControllerProvider.notifier)
        .deleteHabit(1);

    expect(success, isTrue);
    expect(repository.habits, isEmpty);
  });

  test('exposes repository failures as error messages', () async {
    repository.failure = StateError('Database unavailable.');

    await container.read(habitControllerProvider.notifier).createHabit(_input);

    expect(
      container.read(habitControllerProvider).errorMessage,
      'Database unavailable.',
    );
  });

  test('prevents duplicate submissions while saving', () async {
    repository.slow = true;
    final controller = container.read(habitControllerProvider.notifier);

    final first = controller.createHabit(_input);
    final duplicate = controller.createHabit(_input);
    await Future.wait([first, duplicate]);

    expect(repository.createCalls, 1);
  });
}
