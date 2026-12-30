import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/settings/presentation/providers/settings_providers.dart';
import '../features/settings/domain/models/app_settings.dart';
import 'router/app_router.dart';
import 'theme/app_theme.dart';

class HabitFlowApp extends ConsumerWidget {
  HabitFlowApp({super.key});

  final AppRouter _appRouter = AppRouter();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(appSettingsProvider);
    return MaterialApp.router(
      title: 'HabitFlow',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: settings.themeMode.toThemeMode,
      routerConfig: _appRouter.router,
    );
  }
}
