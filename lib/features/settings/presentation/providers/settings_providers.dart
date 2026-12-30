import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/repositories/settings_repository.dart';
import '../../domain/models/app_settings.dart';

/// Overridden in `main.dart` with the initialized SharedPreferences instance.
/// Nullable so existing widget tests can run without platform plugins.
final sharedPreferencesProvider = Provider<SharedPreferences?>((_) => null);

final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  return SharedPreferencesSettingsRepository(
    ref.watch(sharedPreferencesProvider),
  );
});

class AppSettingsController extends Notifier<AppSettings> {
  @override
  AppSettings build() {
    return ref.watch(settingsRepositoryProvider).load();
  }

  Future<void> setThemeMode(AppThemeMode mode) async {
    if (state.themeMode == mode) return;
    final updated = state.copyWith(themeMode: mode);
    state = updated;
    await ref.read(settingsRepositoryProvider).save(updated);
  }

  Future<void> setWeekStart(WeekStart weekStart) async {
    if (state.weekStart == weekStart) return;
    final updated = state.copyWith(weekStart: weekStart);
    state = updated;
    await ref.read(settingsRepositoryProvider).save(updated);
  }

  Future<void> reset() async {
    state = await ref.read(settingsRepositoryProvider).reset();
  }
}

final appSettingsProvider =
    NotifierProvider<AppSettingsController, AppSettings>(
      AppSettingsController.new,
    );

/// Version string sourced from package metadata, never hardcoded.
final appVersionProvider = FutureProvider<String>((ref) async {
  try {
    final info = await PackageInfo.fromPlatform();
    return info.buildNumber.isEmpty
        ? info.version
        : '${info.version}+${info.buildNumber}';
  } catch (_) {
    return 'Unavailable';
  }
});
