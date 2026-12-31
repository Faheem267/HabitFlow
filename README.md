# HabitFlow

A simple offline-first Flutter application for building and tracking daily and weekly habits.

Habits and completion records are stored locally with Drift and SQLite. App preferences are stored locally with SharedPreferences.

## Features

- Create, edit and delete habits.
- Daily and weekly habit tracking.
- Current and longest streak tracking.
- Dashboard with separate daily and weekly progress.
- Calendar-based habit history.
- Completion indicators and selected-date details.
- Statistics with charts and habit performance.
- Last 7 days, last 30 days and all-time statistics.
- Light, dark and system theme support.
- Configurable calendar week start.
- Offline-first local storage using SQLite.
- Settings persistence.

## Tech Stack

- Flutter
- Dart
- Material 3
- Riverpod
- GoRouter
- Drift
- SQLite
- SharedPreferences
- fl_chart
- package_info_plus

## Project Structure

The app uses a feature-first structure. Each feature groups its data, domain, and presentation code, while `app` and `core` hold shared theme/routing and database/utility code.

```text
lib/
├── app/             Theme, app widget, and routing
├── core/            Database setup and shared utilities
├── features/
│   ├── dashboard/   Home screen and progress summaries
│   ├── habits/      Models, repositories, providers, form and cards
│   ├── history/     Calendar and selected-date history
│   ├── statistics/  Statistics calculation and charts
│   └── settings/    Theme, week start, and preferences
└── main.dart

test/                Unit, repository, and widget tests
```

## Setup

1. Clone the repository.
2. Open the project in Android Studio or VS Code.
3. Run `flutter pub get`.
4. Run `flutter run`.

## Build and Tests

```bash
dart format .
flutter analyze
flutter test
flutter build apk --debug
flutter build apk --release
```

## Screenshots

Screenshots captured from a running debug build are in [`docs/screenshots/`](docs/screenshots/).

| Dashboard | Add/Edit Habit | History |
| --- | --- | --- |
| ![Dashboard](docs/screenshots/dashboard.png) | ![Add/Edit Habit](docs/screenshots/habit_form.png) | ![History](docs/screenshots/history.png) |

| Statistics | Settings |
| --- | --- |
| ![Statistics](docs/screenshots/statistics.png) | ![Settings](docs/screenshots/settings.png) |

## Notes

- Habit and completion data are stored locally using Drift/SQLite.
- Completion records are unique per habit and calendar date.
- Habit deletion cascades to its completion records.
- Weekly tracking uses ISO week rules.
- App preferences are stored locally.
- No backend, authentication or cloud sync is included.
