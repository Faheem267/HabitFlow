import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../habits/presentation/providers/habit_completion_providers.dart';
import '../../../habits/presentation/providers/habit_providers.dart';
import '../../domain/models/statistics_models.dart';
import '../../domain/services/habit_statistics_calculator.dart';

class StatisticsDateRangeNotifier extends Notifier<StatisticsDateRange> {
  @override
  StatisticsDateRange build() => StatisticsDateRange.last7Days;

  void select(StatisticsDateRange range) => state = range;
}

final statisticsDateRangeProvider =
    NotifierProvider<StatisticsDateRangeNotifier, StatisticsDateRange>(
      StatisticsDateRangeNotifier.new,
    );

final habitStatisticsCalculatorProvider = Provider<HabitStatisticsCalculator>((
  ref,
) {
  return HabitStatisticsCalculator(ref.watch(habitStreakCalculatorProvider));
});

final habitStatisticsProvider = Provider<StatisticsSnapshot?>((ref) {
  final habits = ref.watch(habitsProvider).value;
  final completions = ref.watch(habitCompletionsProvider).value;
  if (habits == null || completions == null) return null;

  return ref
      .watch(habitStatisticsCalculatorProvider)
      .build(
        habits: habits,
        completions: completions,
        referenceDate: ref.watch(referenceDateProvider),
        range: ref.watch(statisticsDateRangeProvider),
      );
});
