# HabitFlow

HabitFlow is an offline-first, Material 3 habit-tracking app built with Flutter. Day 2 adds persistent local habit management on top of the Day 1 foundation.

## Current Implemented Features

### Foundation
- Flutter app foundation with Riverpod (`ProviderScope`) and GoRouter.
- Material 3 light and dark themes with centralized colors and typography.
- Bottom navigation with Home, History, Statistics, and Settings.
- Dashboard with greeting, formatted date, progress summary, and habit list.

### Habit Management (Day 2)
- Local SQLite persistence using Drift.
- Habit creation, editing, and deletion with confirmation.
- Dashboard stream updates automatically after database changes.
- Reusable form with title validation, optional description, daily/weekly frequency, color palette, and stable icon keys.
- Loading, empty, populated, and error UI states.
- Automated tests for repository, controller, and widget flows.

## Not Implemented Yet

- Daily completion tracking and streaks
- Calendar/history data and statistics charts
- Notifications, authentication, or cloud sync
- Advanced settings and habit scheduling by weekdays

## Technology Stack

- Flutter / Dart with sound null safety
- Material 3
- `flutter_riverpod` for state management
- `go_router` for navigation
- `drift` + `drift_flutter` for local SQLite persistence

## Project Structure

```text
lib/
├── app/
│   ├── app.dart
│   ├── router/
│   │   ├── app_router.dart
│   │   └── app_routes.dart
│   └── theme/
├── core/
│   ├── database/
│   │   ├── app_database.dart
│   │   └── app_database.g.dart
│   ├── utils/
│   └── widgets/
├── features/
│   ├── dashboard/
│   │   └── presentation/
│   └── habits/
│       ├── data/
│       │   ├── repositories/
│       │   └── tables/
│       ├── domain/
│       │   ├── models/
│       │   └── repositories/
│       └── presentation/
│           ├── providers/
│           ├── screens/
│           └── widgets/
└── main.dart
```

## Code Generation

Drift-generated files are committed. After changing tables or queries, regenerate with:

```bash
dart run build_runner build --delete-conflicting-outputs
```

## Getting Started

```bash
flutter pub get
flutter run
```

## Verification

```bash
dart format lib test
flutter analyze
flutter test
flutter build apk --debug
```

## Development Progress

- [x] Day 1 — Project foundation, theme, routing, dashboard UI
- [x] Day 2 — Local database and habit CRUD
- [ ] Day 3 — Daily completion tracking
- [ ] Day 4 — History and statistics
- [ ] Day 5 — Polish and settings
