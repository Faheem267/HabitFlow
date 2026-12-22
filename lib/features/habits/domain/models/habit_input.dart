import 'habit_frequency.dart';

class HabitInput {
  const HabitInput({
    required this.title,
    required this.description,
    required this.frequency,
    required this.color,
    required this.iconKey,
  });

  final String title;
  final String? description;
  final HabitFrequency frequency;
  final int color;
  final String iconKey;

  static const int maxTitleLength = 80;
  static const int maxDescriptionLength = 300;

  String? validateTitle() {
    final trimmed = title.trim();
    if (trimmed.isEmpty) return 'Habit title is required.';
    if (trimmed.length > maxTitleLength) {
      return 'Title must be $maxTitleLength characters or fewer.';
    }
    return null;
  }

  String? validateDescription() {
    final value = description?.trim() ?? '';
    if (value.length > maxDescriptionLength) {
      return 'Description must be $maxDescriptionLength characters or fewer.';
    }
    return null;
  }

  bool get isValid => validateTitle() == null && validateDescription() == null;

  String get normalizedTitle => title.trim();

  String? get normalizedDescription {
    final value = description?.trim() ?? '';
    return value.isEmpty ? null : value;
  }
}
