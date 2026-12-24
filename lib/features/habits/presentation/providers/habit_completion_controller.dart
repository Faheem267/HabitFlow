import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/date_utils.dart';
import '../../domain/models/habit_frequency.dart';
import 'habit_completion_providers.dart';
import 'habit_providers.dart';

enum HabitCompletionStatus { idle, saving }

class HabitCompletionControllerState {
  const HabitCompletionControllerState({
    this.status = HabitCompletionStatus.idle,
    this.savingHabitId,
    this.errorMessage,
  });

  final HabitCompletionStatus status;
  final int? savingHabitId;
  final String? errorMessage;

  bool get isSaving => status == HabitCompletionStatus.saving;

  bool isSavingHabit(int habitId) => isSaving && savingHabitId == habitId;

  HabitCompletionControllerState copyWith({
    HabitCompletionStatus? status,
    int? savingHabitId,
    String? errorMessage,
    bool clearError = false,
    bool clearSavingHabit = false,
  }) {
    return HabitCompletionControllerState(
      status: status ?? this.status,
      savingHabitId: clearSavingHabit
          ? null
          : savingHabitId ?? this.savingHabitId,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    );
  }
}

class HabitCompletionController
    extends Notifier<HabitCompletionControllerState> {
  @override
  HabitCompletionControllerState build() =>
      const HabitCompletionControllerState();

  /// Toggles completion for [habitId] on the period containing [date].
  ///
  /// Daily habits use the exact calendar day; weekly habits use the ISO week.
  Future<bool> toggleCompletion(int habitId, {required DateTime date}) async {
    if (state.isSaving) return false;
    state = state.copyWith(
      status: HabitCompletionStatus.saving,
      savingHabitId: habitId,
      clearError: true,
    );

    try {
      final referenceDate = AppDateUtils.normalizeDate(
        ref.read(referenceDateProvider),
      );
      final targetDate = AppDateUtils.normalizeDate(date);
      if (targetDate.isAfter(referenceDate)) {
        throw StateError('Future dates cannot be completed.');
      }

      final habit = await ref
          .read(habitRepositoryProvider)
          .getHabitById(habitId);
      if (habit == null) {
        throw StateError('This habit no longer exists.');
      }

      final repository = ref.read(habitCompletionRepositoryProvider);
      final isDaily = habit.frequency == HabitFrequency.daily;
      final isCompleted = isDaily
          ? await repository.isCompleted(habitId, targetDate)
          : await repository.isCompletedInWeek(habitId, targetDate);

      if (isCompleted) {
        if (isDaily) {
          await repository.undoCompletion(habitId, targetDate);
        } else {
          await repository.undoCompletionInWeek(habitId, targetDate);
        }
      } else {
        await repository.completeHabit(habitId, targetDate);
      }

      state = const HabitCompletionControllerState();
      return true;
    } catch (error) {
      state = state.copyWith(
        status: HabitCompletionStatus.idle,
        clearSavingHabit: true,
        errorMessage: _message(error),
      );
      return false;
    }
  }

  void clearError() {
    if (state.errorMessage != null) {
      state = state.copyWith(clearError: true);
    }
  }

  String _message(Object error) {
    if (error is StateError) return error.message;
    return 'Unable to update completion. Please try again.';
  }
}

final habitCompletionControllerProvider =
    NotifierProvider<HabitCompletionController, HabitCompletionControllerState>(
      HabitCompletionController.new,
    );
