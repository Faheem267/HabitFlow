import 'package:flutter/material.dart';

enum AppThemeMode { system, light, dark }

extension AppThemeModeX on AppThemeMode {
  String get storageValue => name;

  ThemeMode get toThemeMode {
    switch (this) {
      case AppThemeMode.system:
        return ThemeMode.system;
      case AppThemeMode.light:
        return ThemeMode.light;
      case AppThemeMode.dark:
        return ThemeMode.dark;
    }
  }

  static AppThemeMode fromStorage(String? value) {
    for (final mode in AppThemeMode.values) {
      if (mode.storageValue == value) return mode;
    }
    return AppThemeMode.system;
  }
}

enum WeekStart { monday, sunday }

extension WeekStartX on WeekStart {
  String get storageValue => name;

  /// Dart's `DateTime.weekday` value for the first calendar column.
  int get firstWeekday => this == WeekStart.monday ? 1 : 7;

  static WeekStart fromStorage(String? value) {
    for (final start in WeekStart.values) {
      if (start.storageValue == value) return start;
    }
    return WeekStart.monday;
  }
}

class AppSettings {
  const AppSettings({
    this.themeMode = AppThemeMode.system,
    this.weekStart = WeekStart.monday,
  });

  final AppThemeMode themeMode;
  final WeekStart weekStart;

  AppSettings copyWith({AppThemeMode? themeMode, WeekStart? weekStart}) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      weekStart: weekStart ?? this.weekStart,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AppSettings &&
          other.themeMode == themeMode &&
          other.weekStart == weekStart;

  @override
  int get hashCode => Object.hash(themeMode, weekStart);
}
