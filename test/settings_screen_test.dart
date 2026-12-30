import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habitflow/features/habits/domain/models/habit_frequency.dart';
import 'package:habitflow/features/settings/data/repositories/settings_repository.dart';
import 'package:habitflow/features/settings/domain/models/app_settings.dart';

import 'helpers/day4_test_helpers.dart';

Future<void> openTab(WidgetTester tester, String label) async {
  await tester.tap(
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label)),
  );
  await tester.pumpAndSettle();
}

Future<void> chooseOption(
  WidgetTester tester,
  String tileTitle,
  String option,
) async {
  await tester.tap(find.text(tileTitle));
  await tester.pumpAndSettle();
  await tester.tap(find.text(option));
  await tester.pumpAndSettle();
}

void main() {
  final now = DateTime(2026, 12, 24, 14, 20);

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('dev.fluttercommunity.plus/package_info'),
          null,
        );
  });

  test('repository defaults and persists theme and week start', () async {
    final prefs = await mockPreferences();
    final repository = SharedPreferencesSettingsRepository(prefs);

    expect(repository.load().themeMode, AppThemeMode.system);
    expect(repository.load().weekStart, WeekStart.monday);

    await repository.save(
      const AppSettings(
        themeMode: AppThemeMode.dark,
        weekStart: WeekStart.sunday,
      ),
    );
    expect(repository.load().themeMode, AppThemeMode.dark);
    expect(repository.load().weekStart, WeekStart.sunday);

    final reset = await repository.reset();
    expect(reset, const AppSettings());
    expect(
      prefs.containsKey(SharedPreferencesSettingsRepository.themeModeKey),
      isFalse,
    );
    expect(
      prefs.containsKey(SharedPreferencesSettingsRepository.weekStartKey),
      isFalse,
    );
  });

  testWidgets('settings show defaults and About from package metadata', (
    WidgetTester tester,
  ) async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('dev.fluttercommunity.plus/package_info'),
          (call) async => call.method == 'getAll'
              ? {
                  'appName': 'HabitFlow',
                  'packageName': 'com.habitflow.app',
                  'version': '1.2.3',
                  'buildNumber': '4',
                }
              : null,
        );
    final prefs = await mockPreferences();

    await tester.pumpWidget(
      pumpTestApp(FakeHabitRepository(), preferences: prefs, now: now),
    );
    await openTab(tester, 'Settings');

    expect(find.text('Theme mode'), findsOneWidget);
    expect(find.text('System default'), findsOneWidget);
    expect(find.text('Week start'), findsOneWidget);
    expect(find.text('Monday (default)'), findsOneWidget);
    expect(find.text('HabitFlow'), findsOneWidget);
    expect(
      find.text(
        'Build better habits with offline-first tracking and clear progress insights.',
      ),
      findsOneWidget,
    );
    expect(find.text('Version'), findsOneWidget);
    expect(find.text('1.2.3+4'), findsOneWidget);
  });

  testWidgets('theme mode changes apply immediately and persist', (
    WidgetTester tester,
  ) async {
    final prefs = await mockPreferences();

    await tester.pumpWidget(
      pumpTestApp(FakeHabitRepository(), preferences: prefs, now: now),
    );
    await openTab(tester, 'Settings');

    await chooseOption(tester, 'Theme mode', 'Dark');
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.dark,
    );
    expect(find.text('Dark'), findsOneWidget);
    expect(
      prefs.getString(SharedPreferencesSettingsRepository.themeModeKey),
      'dark',
    );

    await chooseOption(tester, 'Theme mode', 'Light');
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.light,
    );
    expect(
      prefs.getString(SharedPreferencesSettingsRepository.themeModeKey),
      'light',
    );

    await chooseOption(tester, 'Theme mode', 'System default');
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.system,
    );
  });

  testWidgets('week start changes calendar presentation only', (
    WidgetTester tester,
  ) async {
    final prefs = await mockPreferences();
    final habits = FakeHabitRepository([
      makeHabit(
        id: 1,
        title: 'Weekly review',
        frequency: HabitFrequency.weekly,
        createdAt: DateTime(2026, 12, 1),
      ),
    ]);
    final completions = FakeHabitCompletionRepository([
      makeCompletion(1, DateTime(2026, 12, 21)),
    ]);

    await tester.pumpWidget(
      pumpTestApp(
        habits,
        completions: completions,
        preferences: prefs,
        now: now,
      ),
    );
    await openTab(tester, 'Settings');
    await chooseOption(tester, 'Week start', 'Sunday');

    expect(
      prefs.getString(SharedPreferencesSettingsRepository.weekStartKey),
      'sunday',
    );

    await openTab(tester, 'History');
    final labels = tester
        .widgetList<Text>(find.byType(Text))
        .map((text) => text.data)
        .toList();
    expect(labels.indexOf('Sun'), lessThan(labels.indexOf('Mon')));

    // Weekly streak rules remain ISO-week based (Monday Dec 21).
    await openTab(tester, 'Statistics');
    expect(find.text('1 current streak'), findsOneWidget);
    expect(find.text('1 of 1 completed'), findsOneWidget);
  });

  testWidgets('reset confirmation cancels without changing preferences', (
    WidgetTester tester,
  ) async {
    final prefs = await mockPreferences({
      SharedPreferencesSettingsRepository.themeModeKey: 'dark',
      SharedPreferencesSettingsRepository.weekStartKey: 'sunday',
    });

    await tester.pumpWidget(
      pumpTestApp(FakeHabitRepository(), preferences: prefs, now: now),
    );
    await openTab(tester, 'Settings');
    expect(find.text('Dark'), findsOneWidget);
    expect(find.text('Sunday'), findsOneWidget);

    await tester.ensureVisible(find.text('Reset settings'));
    await tester.tap(find.text('Reset settings'));
    await tester.pumpAndSettle();
    expect(find.text('Reset settings?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(find.text('Dark'), findsOneWidget);
    expect(find.text('Sunday'), findsOneWidget);
    expect(
      prefs.getString(SharedPreferencesSettingsRepository.themeModeKey),
      'dark',
    );
  });

  testWidgets('confirmed reset restores defaults without touching habit data', (
    WidgetTester tester,
  ) async {
    final prefs = await mockPreferences({
      SharedPreferencesSettingsRepository.themeModeKey: 'dark',
      SharedPreferencesSettingsRepository.weekStartKey: 'sunday',
    });
    final habits = FakeHabitRepository([
      makeHabit(id: 1, title: 'Keep me', createdAt: DateTime(2026, 1, 1)),
    ]);
    final completions = FakeHabitCompletionRepository([
      makeCompletion(1, DateTime(2026, 12, 24)),
    ]);

    await tester.pumpWidget(
      pumpTestApp(
        habits,
        completions: completions,
        preferences: prefs,
        now: now,
      ),
    );
    await openTab(tester, 'Settings');

    await tester.ensureVisible(find.text('Reset settings'));
    await tester.tap(find.text('Reset settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reset'));
    await tester.pumpAndSettle();

    expect(find.text('Settings restored to defaults.'), findsOneWidget);
    expect(find.text('System default'), findsOneWidget);
    expect(find.text('Monday (default)'), findsOneWidget);
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.system,
    );
    expect(
      prefs.containsKey(SharedPreferencesSettingsRepository.themeModeKey),
      isFalse,
    );
    expect(
      prefs.containsKey(SharedPreferencesSettingsRepository.weekStartKey),
      isFalse,
    );
    expect(habits.habits, hasLength(1));
    expect(completions.completions, hasLength(1));
  });

  test('invalid stored values fall back to defaults', () {
    expect(AppThemeModeX.fromStorage('unknown'), AppThemeMode.system);
    expect(WeekStartX.fromStorage('unknown'), WeekStart.monday);
    expect(AppThemeMode.dark.toThemeMode, ThemeMode.dark);
    expect(WeekStart.sunday.firstWeekday, 7);
  });
}
