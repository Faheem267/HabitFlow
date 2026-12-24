import '../models/habit_completion.dart';

abstract interface class HabitCompletionRepository {
  Stream<List<HabitCompletion>> watchCompletions();

  Stream<List<HabitCompletion>> watchCompletionsForHabit(int habitId);

  Stream<List<HabitCompletion>> watchCompletionsForDate(DateTime date);

  Future<void> completeHabit(int habitId, DateTime date);

  Future<void> undoCompletion(int habitId, DateTime date);

  Future<bool> isCompleted(int habitId, DateTime date);

  Future<bool> isCompletedInWeek(int habitId, DateTime date);

  Future<void> undoCompletionInWeek(int habitId, DateTime date);
}
