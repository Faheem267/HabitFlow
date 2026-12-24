class HabitCompletion {
  const HabitCompletion({
    required this.id,
    required this.habitId,
    required this.completedOn,
    required this.createdAt,
  });

  final int id;
  final int habitId;

  /// Normalized local calendar date (midnight).
  final DateTime completedOn;
  final DateTime createdAt;
}
