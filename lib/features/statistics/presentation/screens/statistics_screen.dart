import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../habits/domain/models/habit.dart';
import '../../../habits/presentation/providers/habit_providers.dart';
import '../../domain/models/statistics_models.dart';
import '../providers/statistics_providers.dart';
import '../widgets/completion_chart_card.dart';
import '../widgets/habit_performance_card.dart';
import '../widgets/statistic_card.dart';

class StatisticsScreen extends ConsumerWidget {
  const StatisticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final habitsAsync = ref.watch(habitsProvider);
    final snapshot = ref.watch(habitStatisticsProvider);
    final range = ref.watch(statisticsDateRangeProvider);

    return SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final horizontalPadding = constraints.maxWidth > 720 ? 28.0 : 20.0;
          return Align(
            alignment: Alignment.topCenter,
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                horizontalPadding,
                20,
                horizontalPadding,
                24,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Statistics', style: theme.textTheme.headlineSmall),
                    const SizedBox(height: 6),
                    Text(
                      'Insights from your saved habit completions.',
                      style: theme.textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 20),
                    _RangeSelector(
                      selected: range,
                      onSelected: (next) => ref
                          .read(statisticsDateRangeProvider.notifier)
                          .select(next),
                    ),
                    const SizedBox(height: 16),
                    if (habitsAsync.hasError)
                      _StatisticsErrorState(
                        onRetry: () => ref.invalidate(habitsProvider),
                      )
                    else if (snapshot == null)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.symmetric(vertical: 48),
                          child: CircularProgressIndicator(),
                        ),
                      )
                    else ...[
                      LayoutBuilder(
                        builder: (context, gridConstraints) {
                          final columns = gridConstraints.maxWidth >= 560
                              ? 2
                              : 1;
                          return GridView.count(
                            crossAxisCount: columns,
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            mainAxisSpacing: 12,
                            crossAxisSpacing: 12,
                            childAspectRatio: columns == 2 ? 1.5 : 2.2,
                            children: [
                              StatisticCard(
                                label: 'Total habits',
                                value: '${snapshot.overview.totalHabits}',
                                icon: Icons.apps_rounded,
                              ),
                              StatisticCard(
                                label: 'Total completions',
                                value: '${snapshot.overview.totalCompletions}',
                                icon: Icons.check_circle_outline_rounded,
                                caption: 'All saved completions',
                              ),
                              StatisticCard(
                                label: 'Active habits',
                                value: '${snapshot.overview.activeHabits}',
                                icon: Icons.local_fire_department_rounded,
                                caption: 'With a current streak',
                              ),
                              StatisticCard(
                                label: 'Best current streak',
                                value: '${snapshot.overview.bestCurrentStreak}',
                                icon: Icons.emoji_events_rounded,
                                caption:
                                    snapshot.overview.bestCurrentStreak == 1
                                    ? 'day or week'
                                    : 'days or weeks',
                              ),
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 16),
                      CompletionChartCard(summary: snapshot.rangeSummary),
                      const SizedBox(height: 16),
                      _BreakdownCard(breakdown: snapshot.breakdown),
                      const SizedBox(height: 16),
                      _HabitPerformanceList(
                        habits: habitsAsync.value ?? const [],
                        statistics: snapshot.habitStatistics,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _RangeSelector extends StatelessWidget {
  const _RangeSelector({required this.selected, required this.onSelected});

  final StatisticsDateRange selected;
  final ValueChanged<StatisticsDateRange> onSelected;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final option in StatisticsDateRange.values)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(option.label),
                selected: selected == option,
                onSelected: (_) => onSelected(option),
              ),
            ),
        ],
      ),
    );
  }
}

class _BreakdownCard extends StatelessWidget {
  const _BreakdownCard({required this.breakdown});

  final CompletionBreakdown breakdown;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Daily vs Weekly', style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              'Period states as of today, using daily and ISO-week rules.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            _BreakdownRow(
              title: 'Daily habits',
              completed: breakdown.dailyCompleted,
              total: breakdown.dailyTotal,
              pending: breakdown.dailyPending,
              color: colorScheme.primary,
            ),
            const SizedBox(height: 12),
            _BreakdownRow(
              title: 'Weekly habits',
              completed: breakdown.weeklyCompleted,
              total: breakdown.weeklyTotal,
              pending: breakdown.weeklyPending,
              color: colorScheme.tertiary,
            ),
          ],
        ),
      ),
    );
  }
}

class _BreakdownRow extends StatelessWidget {
  const _BreakdownRow({
    required this.title,
    required this.completed,
    required this.total,
    required this.pending,
    required this.color,
  });

  final String title;
  final int completed;
  final int total;
  final int pending;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final progress = total == 0 ? 0.0 : completed / total;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text(title, style: theme.textTheme.bodyLarge)),
            Text(
              '$completed of $total completed',
              style: theme.textTheme.labelLarge?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 8,
            backgroundColor: colorScheme.surfaceContainerHighest,
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          '$completed done · $pending pending',
          style: theme.textTheme.bodySmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _HabitPerformanceList extends StatelessWidget {
  const _HabitPerformanceList({required this.habits, required this.statistics});

  final List<Habit> habits;
  final List<HabitStatistics> statistics;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final byId = {for (final habit in habits) habit.id: habit};

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Habit Performance', style: theme.textTheme.titleMedium),
        const SizedBox(height: 4),
        Text(
          'All-time streaks and completion rates per habit.',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 12),
        if (statistics.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Center(
                child: Text(
                  'Add a habit to see performance insights.',
                  style: theme.textTheme.bodyMedium,
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          )
        else
          ...statistics.map((stats) {
            final habit = byId[stats.habitId];
            if (habit == null) return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: HabitPerformanceCard(habit: habit, statistics: stats),
            );
          }),
      ],
    );
  }
}

class _StatisticsErrorState extends StatelessWidget {
  const _StatisticsErrorState({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Icon(Icons.error_outline, color: theme.colorScheme.error, size: 36),
            const SizedBox(height: 12),
            Text(
              'Unable to load statistics.',
              style: theme.textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Please check your device storage and try again.',
              style: theme.textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton(onPressed: onRetry, child: const Text('Try again')),
          ],
        ),
      ),
    );
  }
}
