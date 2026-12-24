import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../habits/domain/models/habit.dart';
import '../../../habits/domain/models/habit_completion.dart';
import '../../../habits/domain/services/habit_tracking_summary.dart';
import '../../../habits/presentation/providers/habit_completion_controller.dart';
import '../../../habits/presentation/providers/habit_completion_providers.dart';
import '../../../habits/presentation/providers/habit_controller.dart';
import '../../../habits/presentation/providers/habit_providers.dart';
import '../../../habits/presentation/widgets/habit_card.dart';
import '../widgets/empty_habits_state.dart';
import '../widgets/progress_summary_card.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key, DateTime? now}) : _now = now;

  final DateTime? _now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final DateTime now = _now ?? ref.watch(referenceDateProvider);
    final greeting = DateFormatter.greeting(now);
    final dateLabel = DateFormatter.longDate(now);
    final habitsAsync = ref.watch(habitsProvider);
    final completionsAsync = ref.watch(habitCompletionsProvider);
    final summary = ref.watch(habitTrackingSummaryProvider);
    final completionState = ref.watch(habitCompletionControllerProvider);

    ref.listen(habitCompletionControllerProvider, (previous, next) {
      final message = next.errorMessage;
      if (message != null && message != previous?.errorMessage) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(message)));
        ref.read(habitCompletionControllerProvider.notifier).clearError();
      }
    });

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
                constraints: const BoxConstraints(maxWidth: 860),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _DashboardHeader(greeting: greeting, dateLabel: dateLabel),
                    const SizedBox(height: 24),
                    Column(
                      children: [
                        ProgressSummaryCard(
                          completed: summary?.dailyCompleted ?? 0,
                          total: summary?.dailyTotal ?? 0,
                        ),
                        const SizedBox(height: 12),
                        ProgressSummaryCard(
                          completed: summary?.weeklyCompleted ?? 0,
                          total: summary?.weeklyTotal ?? 0,
                          title: 'Weekly Progress',
                          subtitle: 'One completion counts for the whole week.',
                          unitLabel: 'weekly habits',
                        ),
                      ],
                    ),
                    const SizedBox(height: 28),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            "Today's Habits",
                            style: theme.textTheme.titleLarge,
                          ),
                        ),
                        _HabitCountBadge(
                          count: habitsAsync.value?.length ?? 0,
                          show:
                              habitsAsync.hasValue &&
                              !completionsAsync.hasError,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Build momentum one small action at a time.',
                      style: theme.textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 16),
                    _buildBody(
                      context,
                      ref,
                      habitsAsync,
                      completionsAsync,
                      summary,
                      completionState,
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    WidgetRef ref,
    AsyncValue<List<Habit>> habitsAsync,
    AsyncValue<List<HabitCompletion>> completionsAsync,
    HabitTrackingSummary? summary,
    HabitCompletionControllerState completionState,
  ) {
    void retry() {
      ref.invalidate(habitsProvider);
      ref.invalidate(habitCompletionsProvider);
    }

    if (habitsAsync.hasError || completionsAsync.hasError) {
      return _ErrorState(onRetry: retry);
    }
    return habitsAsync.when(
      data: (habits) =>
          _buildHabits(context, ref, habits, summary, completionState),
      loading: () => const Center(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 32),
          child: CircularProgressIndicator(),
        ),
      ),
      error: (error, stackTrace) => _ErrorState(onRetry: retry),
    );
  }

  Widget _buildHabits(
    BuildContext context,
    WidgetRef ref,
    List<Habit> habits,
    HabitTrackingSummary? summary,
    HabitCompletionControllerState completionState,
  ) {
    if (habits.isEmpty) {
      return EmptyHabitsState(
        onAddHabit: () => context.pushNamed(AppRoutes.addHabitName),
      );
    }

    return Column(
      children: [
        for (final habit in habits)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: HabitCard(
              habit: habit,
              isCompleted:
                  summary?.statusByHabitId[habit.id]?.isCompleted ?? false,
              currentStreak:
                  summary?.statusByHabitId[habit.id]?.streak.currentStreak ?? 0,
              isSaving: completionState.isSavingHabit(habit.id),
              onToggleCompletion: () => _toggleCompletion(context, ref, habit),
              onEdit: () => context.pushNamed(
                AppRoutes.editHabitName,
                pathParameters: {'id': habit.id.toString()},
              ),
              onDelete: () => _confirmDelete(context, ref, habit),
            ),
          ),
      ],
    );
  }

  Future<void> _toggleCompletion(
    BuildContext context,
    WidgetRef ref,
    Habit habit,
  ) async {
    final now = ref.read(referenceDateProvider);
    final success = await ref
        .read(habitCompletionControllerProvider.notifier)
        .toggleCompletion(habit.id, date: now);
    if (!context.mounted || !success) return;

    final isCompleted =
        ref
            .read(habitTrackingSummaryProvider)
            ?.statusByHabitId[habit.id]
            ?.isCompleted ??
        false;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          isCompleted ? '${habit.title} completed.' : 'Completion undone.',
        ),
        duration: const Duration(milliseconds: 1600),
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    Habit habit,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete habit?'),
        content: const Text('Are you sure you want to delete this habit?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;

    final success = await ref
        .read(habitControllerProvider.notifier)
        .deleteHabit(habit.id);

    if (!context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          success
              ? 'Habit deleted.'
              : (ref.read(habitControllerProvider).errorMessage ??
                    'Unable to delete this habit.'),
        ),
      ),
    );
  }
}

class _HabitCountBadge extends StatelessWidget {
  const _HabitCountBadge({required this.count, required this.show});

  final int count;
  final bool show;

  @override
  Widget build(BuildContext context) {
    if (!show) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        '$count',
        style: theme.textTheme.labelLarge?.copyWith(
          color: colorScheme.onSecondaryContainer,
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.onRetry});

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
              'Unable to load habits.',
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

class _DashboardHeader extends StatelessWidget {
  const _DashboardHeader({required this.greeting, required this.dateLabel});

  final String greeting;
  final String dateLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                Icons.check_circle_outline_rounded,
                color: colorScheme.primary,
              ),
            ),
            const SizedBox(width: 12),
            Text(
              'HabitFlow',
              style: theme.textTheme.titleMedium?.copyWith(
                color: colorScheme.primary,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.2,
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Text(greeting, style: theme.textTheme.headlineSmall),
        const SizedBox(height: 6),
        Text(dateLabel, style: theme.textTheme.bodyMedium),
      ],
    );
  }
}
