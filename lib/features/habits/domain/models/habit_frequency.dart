enum HabitFrequency { daily, weekly }

extension HabitFrequencyX on HabitFrequency {
  String get storageValue => name;

  String get label {
    switch (this) {
      case HabitFrequency.daily:
        return 'Daily';
      case HabitFrequency.weekly:
        return 'Weekly';
    }
  }

  static HabitFrequency fromStorage(String value) {
    return HabitFrequency.values.firstWhere(
      (item) => item.name == value,
      orElse: () => HabitFrequency.daily,
    );
  }
}
