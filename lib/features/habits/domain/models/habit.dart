import 'habit_frequency.dart';

class Habit {
  const Habit({
    required this.id,
    required this.title,
    required this.description,
    required this.frequency,
    required this.color,
    required this.iconKey,
    required this.createdAt,
    required this.updatedAt,
  });

  final int id;
  final String title;
  final String? description;
  final HabitFrequency frequency;
  final int color;
  final String iconKey;
  final DateTime createdAt;
  final DateTime updatedAt;
}
