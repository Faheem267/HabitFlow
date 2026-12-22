import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/models/habit_input.dart';
import '../../domain/repositories/habit_repository.dart';
import 'habit_providers.dart';

enum HabitSaveStatus { idle, saving }

class HabitControllerState {
  const HabitControllerState({
    this.status = HabitSaveStatus.idle,
    this.errorMessage,
  });

  final HabitSaveStatus status;
  final String? errorMessage;

  bool get isSaving => status == HabitSaveStatus.saving;

  HabitControllerState copyWith({
    HabitSaveStatus? status,
    String? errorMessage,
    bool clearError = false,
  }) {
    return HabitControllerState(
      status: status ?? this.status,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    );
  }
}

class HabitController extends Notifier<HabitControllerState> {
  @override
  HabitControllerState build() => const HabitControllerState();

  HabitRepository get _repository => ref.read(habitRepositoryProvider);

  Future<int?> createHabit(HabitInput input) {
    return _runSave(() => _repository.createHabit(input));
  }

  Future<bool> updateHabit(int id, HabitInput input) async {
    final result = await _runSave(() async {
      await _repository.updateHabit(id, input);
      return true;
    });
    return result == true;
  }

  Future<bool> deleteHabit(int id) async {
    if (state.isSaving) return false;
    state = state.copyWith(status: HabitSaveStatus.saving, clearError: true);
    try {
      await _repository.deleteHabit(id);
      state = const HabitControllerState();
      return true;
    } catch (error) {
      state = state.copyWith(
        status: HabitSaveStatus.idle,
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

  Future<T?> _runSave<T>(Future<T> Function() action) async {
    if (state.isSaving) return null;
    state = state.copyWith(status: HabitSaveStatus.saving, clearError: true);
    try {
      final result = await action();
      state = const HabitControllerState();
      return result;
    } catch (error) {
      state = state.copyWith(
        status: HabitSaveStatus.idle,
        errorMessage: _message(error),
      );
      return null;
    }
  }

  String _message(Object error) {
    if (error is StateError) return error.message;
    return 'Something went wrong. Please try again.';
  }
}

final habitControllerProvider =
    NotifierProvider<HabitController, HabitControllerState>(
      HabitController.new,
    );
