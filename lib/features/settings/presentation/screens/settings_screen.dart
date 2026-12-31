import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/models/app_settings.dart';
import '../providers/settings_providers.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final settings = ref.watch(appSettingsProvider);
    final versionAsync = ref.watch(appVersionProvider);

    Future<void> showResetDialog() async {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Reset settings?'),
          content: const Text(
            'Theme and week start will return to their defaults. '
            'Your habits and completion history will not be changed.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Reset'),
            ),
          ],
        ),
      );
      if (confirmed == true && context.mounted) {
        await ref.read(appSettingsProvider.notifier).reset();
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Settings restored to defaults.')),
          );
        }
      }
    }

    return SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final horizontalPadding = constraints.maxWidth > 720 ? 28.0 : 20.0;
          return Align(
            alignment: Alignment.topCenter,
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                horizontalPadding,
                20,
                horizontalPadding,
                24,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Settings', style: theme.textTheme.headlineSmall),
                    const SizedBox(height: 6),
                    Text(
                      'Customize how HabitFlow looks and behaves.',
                      style: theme.textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 20),
                    _SettingsSection(
                      title: 'Appearance',
                      children: [
                        ListTile(
                          leading: const Icon(Icons.brightness_auto_rounded),
                          title: const Text('Theme mode'),
                          subtitle: Text(_themeLabel(settings.themeMode)),
                          trailing: const Icon(Icons.arrow_drop_down_rounded),
                          onTap: () async {
                            final chosen = await showDialog<AppThemeMode>(
                              context: context,
                              builder: (dialogContext) =>
                                  _ChoiceDialog<AppThemeMode>(
                                    title: 'Theme mode',
                                    options: [
                                      (AppThemeMode.system, 'System default'),
                                      (AppThemeMode.light, 'Light'),
                                      (AppThemeMode.dark, 'Dark'),
                                    ],
                                    selected: settings.themeMode,
                                  ),
                            );
                            if (chosen != null) {
                              await ref
                                  .read(appSettingsProvider.notifier)
                                  .setThemeMode(chosen);
                            }
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _SettingsSection(
                      title: 'Calendar',
                      children: [
                        ListTile(
                          leading: const Icon(Icons.calendar_view_week_rounded),
                          title: const Text('Week start'),
                          subtitle: Text(_weekStartLabel(settings.weekStart)),
                          trailing: const Icon(Icons.arrow_drop_down_rounded),
                          onTap: () async {
                            final chosen = await showDialog<WeekStart>(
                              context: context,
                              builder: (dialogContext) =>
                                  _ChoiceDialog<WeekStart>(
                                    title: 'Week start',
                                    options: const [
                                      (WeekStart.monday, 'Monday (default)'),
                                      (WeekStart.sunday, 'Sunday'),
                                    ],
                                    selected: settings.weekStart,
                                  ),
                            );
                            if (chosen != null) {
                              await ref
                                  .read(appSettingsProvider.notifier)
                                  .setWeekStart(chosen);
                            }
                          },
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                          child: Text(
                            'Affects the history calendar display only. '
                            'Weekly streaks always follow ISO weeks.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _SettingsSection(
                      title: 'About',
                      children: [
                        ListTile(
                          leading: const Icon(Icons.info_outline_rounded),
                          title: const Text('HabitFlow'),
                          subtitle: const Text(
                            'Build better habits with offline-first '
                            'tracking and clear progress insights.',
                          ),
                        ),
                        ListTile(
                          leading: const Icon(Icons.numbers_rounded),
                          title: const Text('Version'),
                          trailing: Text(
                            versionAsync.value ?? 'Loading...',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Card(
                      child: ListTile(
                        leading: Icon(
                          Icons.restart_alt_rounded,
                          color: colorScheme.error,
                        ),
                        title: Text(
                          'Reset settings',
                          style: TextStyle(color: colorScheme.error),
                        ),
                        subtitle: const Text(
                          'Restore default preferences only.',
                        ),
                        onTap: showResetDialog,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  static String _themeLabel(AppThemeMode mode) {
    return switch (mode) {
      AppThemeMode.system => 'System default',
      AppThemeMode.light => 'Light',
      AppThemeMode.dark => 'Dark',
    };
  }

  static String _weekStartLabel(WeekStart start) {
    return switch (start) {
      WeekStart.monday => 'Monday (default)',
      WeekStart.sunday => 'Sunday',
    };
  }
}

class _SettingsSection extends StatelessWidget {
  const _SettingsSection({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Text(
              title,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          ...children,
        ],
      ),
    );
  }
}

class _ChoiceDialog<T> extends StatelessWidget {
  const _ChoiceDialog({
    required this.title,
    required this.options,
    required this.selected,
  });

  final String title;
  final List<(T, String)> options;
  final T selected;

  @override
  Widget build(BuildContext context) {
    var popped = false;
    void choose(T value) {
      if (popped) return;
      popped = true;
      Navigator.of(context).pop(value);
    }

    return AlertDialog(
      title: Text(title),
      content: RadioGroup<T>(
        groupValue: selected,
        onChanged: (chosen) {
          if (chosen != null) choose(chosen);
        },
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (value, label) in options)
              ListTile(
                title: Text(label),
                leading: Radio<T>(value: value),
                onTap: () => choose(value),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
      ],
    );
  }
}
