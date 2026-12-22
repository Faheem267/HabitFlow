import 'package:flutter/material.dart';

class HabitPresets {
  const HabitPresets._();

  static const List<({String key, IconData icon, String label})> icons = [
    (key: 'fitness', icon: Icons.fitness_center_rounded, label: 'Fitness'),
    (key: 'reading', icon: Icons.menu_book_rounded, label: 'Reading'),
    (key: 'water', icon: Icons.local_drink_rounded, label: 'Water'),
    (
      key: 'meditation',
      icon: Icons.self_improvement_rounded,
      label: 'Meditation',
    ),
    (key: 'sleep', icon: Icons.bedtime_rounded, label: 'Sleep'),
    (
      key: 'general',
      icon: Icons.check_circle_outline_rounded,
      label: 'General',
    ),
  ];

  static const int defaultColor = 0xFF2E7D66;
  static const String defaultIconKey = 'general';

  static const List<({String label, int value})> colors = [
    (label: 'Green', value: defaultColor),
    (label: 'Blue', value: 0xFF2F6FB5),
    (label: 'Purple', value: 0xFF7754B8),
    (label: 'Orange', value: 0xFFD9822B),
    (label: 'Rose', value: 0xFFC25067),
  ];

  static IconData iconFor(String key) {
    for (final preset in icons) {
      if (preset.key == key) return preset.icon;
    }
    return Icons.check_circle_outline_rounded;
  }

  static String labelFor(String key) {
    for (final preset in icons) {
      if (preset.key == key) return preset.label;
    }
    return 'General';
  }
}
