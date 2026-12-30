import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/models/app_settings.dart';

abstract interface class SettingsRepository {
  AppSettings load();

  Future<void> save(AppSettings settings);

  Future<AppSettings> reset();
}

class SharedPreferencesSettingsRepository implements SettingsRepository {
  SharedPreferencesSettingsRepository(this._prefs);

  static const String themeModeKey = 'habitflow.theme_mode';
  static const String weekStartKey = 'habitflow.week_start';

  final SharedPreferences? _prefs;

  @override
  AppSettings load() {
    final prefs = _prefs;
    return AppSettings(
      themeMode: AppThemeModeX.fromStorage(prefs?.getString(themeModeKey)),
      weekStart: WeekStartX.fromStorage(prefs?.getString(weekStartKey)),
    );
  }

  @override
  Future<void> save(AppSettings settings) async {
    final prefs = _prefs;
    if (prefs == null) return;
    await Future.wait([
      prefs.setString(themeModeKey, settings.themeMode.storageValue),
      prefs.setString(weekStartKey, settings.weekStart.storageValue),
    ]);
  }

  @override
  Future<AppSettings> reset() async {
    final prefs = _prefs;
    if (prefs != null) {
      await Future.wait([
        prefs.remove(themeModeKey),
        prefs.remove(weekStartKey),
      ]);
    }
    return const AppSettings();
  }
}
