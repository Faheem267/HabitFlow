# HabitFlow

HabitFlow is a simple, Material 3 habit-tracking app foundation built with Flutter. This repository currently contains the Day 1 milestone: project setup, app architecture, theming, routing, and an initial dashboard UI with placeholder navigation.

## Current Implemented Features (Day 1)

- Flutter app foundation with Riverpod (`ProviderScope`) and GoRouter.
- Material 3 light and dark themes with centralized colors and typography.
- Bottom navigation with four destinations: Home, History, Statistics, and Settings.
- Dashboard screen with:
  - App name and greeting
  - Formatted current date
  - "Today's Progress" summary card (placeholder values: 0 of 0, 0%)
  - "Today's Habits" empty state
  - Temporary "Add Habit" action that shows a coming-soon message
- Placeholder screens for History, Statistics, and Settings (no feature logic yet).
- Basic widget/unit tests for the foundation.

## Not Implemented Yet

The following planned features are intentionally not implemented in Day 1:

- Habit creation, editing, and deletion
- Daily habit completion tracking
- Streaks and progress calculations
- Calendar/history data
- Statistics charts
- Local persistence (Drift/SQLite, SharedPreferences)
- Notifications, authentication, or backend integration

## Technology Stack

- Flutter (stable)
- Dart (sound null safety)
- Material 3
- `flutter_riverpod` for state management
- `go_router` for navigation

Planned (future milestones): Drift/SQLite, SharedPreferences, `fl_chart`.

## Project Structure

```text
lib/
├── app/
│   ├── app.dart
│   ├── router/
│   │   ├── app_router.dart
│   │   └── app_routes.dart
│   └── theme/
│       ├── app_colors.dart
│       ├── app_theme.dart
│       └── app_typography.dart
├── core/
│   ├── utils/
│   │   └── date_formatter.dart
│   └── widgets/
│       └── placeholder_screen.dart
├── features/
│   ├── dashboard/
│   │   └── presentation/
│   │       ├── screens/
│   │       │   └── dashboard_screen.dart
│   │       └── widgets/
│   │           ├── empty_habits_state.dart
│   │           └── progress_summary_card.dart
│   ├── habits/
│   │   ├── data/
│   │   ├── domain/
│   │   └── presentation/
│   ├── history/
│   │   └── presentation/
│   │       └── screens/
│   │           └── history_screen.dart
│   ├── settings/
│   │   └── presentation/
│   │       └── screens/
│   │           └── settings_screen.dart
│   └── statistics/
│       └── presentation/
│           └── screens/
│               └── statistics_screen.dart
└── main.dart
```

## Getting Started

### Prerequisites

- Flutter SDK installed and on your PATH
- Dart SDK (included with Flutter)
- Android Studio / Xcode / emulator or device as needed

### Run the app

```bash
flutter pub get
flutter run
```

### Run checks

```bash
dart format .
flutter analyze
flutter test
flutter build apk --debug
```

## Development Progress

- [x] Day 1 — Project foundation, theme, routing, dashboard UI
- [ ] Day 2 — Habit data model and local persistence
- [ ] Day 3 — Habit creation and daily tracking
- [ ] Day 4 — History and statistics
- [ ] Day 5 — Polish and settings

## Notes

This is a portfolio project in progress. The current milestone focuses on a clean, maintainable foundation rather than feature completeness.
