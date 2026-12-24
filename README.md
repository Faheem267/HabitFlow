# HabitFlow

HabitFlow is an offline-first, Material 3 habit-tracking app built with Flutter. Day 3 adds persistent daily/weekly completion tracking, progress, and streaks on top of local habit management.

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

### Daily & Weekly Tracking (Day 3)
- Persistent completion history in the local `habit_completions` table with normalized local calendar dates, unique `(habit_id, completed_on)` constraint, index, and cascading deletes.
- Non-destructive schema migration from version 1 to 2 that preserves existing habits.
- Daily habits can be completed or undone today; weekly habits count once per ISO week, stay completed for the rest of that week, and reset the next week.
- Clear `Today`/`This week` and `Completed`/`Pending` labels, accessible completion controls, and current streak badges on habit cards.
- Separate Daily and Weekly dashboard progress summaries with `completed of total — X%` (zero-safe).
- Deterministic current and longest streak calculation for consecutive calendar days (daily) and consecutive ISO weeks (weekly), with local date utilities, stream-based Riverpod providers, and repository/controller/streak/widget tests.

## Not Implemented Yet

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
│   │   ├── app_database.g.dart
│   │   └── tables/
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
│       │   ├── repositories/
│       │   └── services/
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

If Dart build hooks reject the AOT builder in your environment, use the JIT fallback:

```bash
dart run build_runner build --delete-conflicting-outputs --force-jit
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
- [x] Day 3 — Daily/weekly completion tracking and streaks
- [ ] Day 4 — History and statistics
- [ ] Day 5 — Polish and settings
