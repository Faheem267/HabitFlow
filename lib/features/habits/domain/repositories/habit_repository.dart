import '../models/habit.dart';
import '../models/habit_input.dart';

abstract class HabitRepository {
  Stream<List<Habit>> watchHabits();

  Future<Habit?> getHabitById(int id);

  Future<int> createHabit(HabitInput input);

  Future<void> updateHabit(int id, HabitInput input);

  Future<void> deleteHabit(int id);
}
