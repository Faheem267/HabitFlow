import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/drift_habit_completion_repository.dart';
import '../../domain/models/habit_completion.dart';
import '../../domain/models/habit_streak.dart';
import '../../domain/repositories/habit_completion_repository.dart';
import '../../domain/services/habit_streak_calculator.dart';
import '../../domain/services/habit_tracking_summary.dart';
import 'habit_providers.dart';

/// Reference date for "today" and "this week" calculations.
/// Overridable in tests to keep behavior deterministic.
final referenceDateProvider = Provider<DateTime>((ref) => DateTime.now());

final habitCompletionRepositoryProvider = Provider<HabitCompletionRepository>(
  (ref) => DriftHabitCompletionRepository(ref.watch(appDatabaseProvider)),
);

final habitCompletionsProvider = StreamProvider<List<HabitCompletion>>((ref) {
  return ref.watch(habitCompletionRepositoryProvider).watchCompletions();
});

final todayCompletionsProvider = StreamProvider<List<HabitCompletion>>((ref) {
  final date = ref.watch(referenceDateProvider);
  return ref
      .watch(habitCompletionRepositoryProvider)
      .watchCompletionsForDate(date);
});

final habitStreakCalculatorProvider = Provider<HabitStreakCalculator>((ref) {
  return const HabitStreakCalculator();
});

final habitTrackingSummaryProvider = Provider<HabitTrackingSummary?>((ref) {
  final referenceDate = ref.watch(referenceDateProvider);
  final habits = ref.watch(habitsProvider).value;
  final completions = ref.watch(habitCompletionsProvider).value;
  if (habits == null || completions == null) return null;

  final calculator = ref.watch(habitStreakCalculatorProvider);
  return HabitTrackingSummaryBuilder(calculator).build(
    habits: habits,
    completions: completions,
    referenceDate: referenceDate,
  );
});

final habitStreakProvider = Provider.family<HabitStreak, int>((ref, habitId) {
  return ref
          .watch(habitTrackingSummaryProvider)
          ?.statusByHabitId[habitId]
          ?.streak ??
      const HabitStreak();
});
