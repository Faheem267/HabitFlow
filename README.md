# HabitFlow

HabitFlow is an offline-first, Material 3 habit-tracking app built with Flutter. Day 4 adds a calendar/history view, real completion statistics, and persistent app preferences on top of local habit management and tracking.

## Current Implemented Features

### Foundation
- Flutter app foundation with Riverpod (`ProviderScope`) and GoRouter.
- Material 3 light and dark themes with centralized colors and typography.
- Bottom navigation with Home, History, Statistics, and Settings; top-level add/edit habit routes.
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

### Calendar & History (Day 4)
- Monthly calendar defaulting to the current month and today, with previous/next month navigation across year boundaries, selected-day and today highlights, and completion dot indicators sourced from saved records.
- Selected-date details showing completed and incomplete habits with icon, title, frequency, and status; habits created after that date are never shown as incomplete, and future dates never show completions.
- Inclusive, timezone-safe `watchCompletionsForDateRange` streams only the displayed month (plus the selected date's month when needed) rather than loading all completions repeatedly.

### Statistics & Insights (Day 4)
- Overview cards for Total habits, Total completions, Active habits, and Best current streak, derived only from saved data.
- Completion overview bar chart (`fl_chart`) with date labels, clear empty state, and Last 7 days / Last 30 days / All time range selection (weekly ISO buckets for All time).
- Separate Daily and Weekly completion breakdowns using the exact Day 3 period rules, plus per-habit current streak, longest streak, total completions, and zero-safe completion rate (new habits are labeled `New` rather than showing a misleading percentage).
- Immutable domain statistics models and a deterministic calculator using an explicit `referenceDate`, ignoring future completions.

### Settings (Day 4)
- Theme mode (System default / Light / Dark) applied immediately via Riverpod.
- Week start (Monday default / Sunday) affecting calendar presentation only; weekly streaks remain ISO-week based.
- About section with app name, short description, and version read from `package_info_plus`.
- Reset settings with confirmation, clearing only `shared_preferences` preferences and never habits or completions.

## Not Implemented Yet

- Notifications, authentication, or cloud sync
- Advanced habit scheduling by weekdays
- Data export/import and multi-device sync

## Technology Stack

- Flutter / Dart with sound null safety
- Material 3
- `flutter_riverpod` for state management
- `go_router` for navigation
- `drift` + `drift_flutter` for local SQLite persistence
- `shared_preferences` for app preferences
- `fl_chart` for statistics charts
- `package_info_plus` for package version metadata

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
│   ├── habits/
│   │   ├── data/
│   │   │   ├── repositories/
│   │   │   └── tables/
│   │   ├── domain/
│   │   │   ├── models/
│   │   │   ├── repositories/
│   │   │   └── services/
│   │   └── presentation/
│   │       ├── providers/
│   │       ├── screens/
│   │       └── widgets/
│   ├── history/
│   │   ├── domain/services/
│   │   └── presentation/
│   │       ├── providers/
│   │       ├── screens/
│   │       └── widgets/
│   ├── statistics/
│   │   ├── domain/
│   │   │   ├── models/
│   │   │   └── services/
│   │   └── presentation/
│   │       ├── providers/
│   │       ├── screens/
│   │       └── widgets/
│   └── settings/
│       ├── data/repositories/
│       ├── domain/models/
│       └── presentation/
│           ├── providers/
│           └── screens/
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
dart format .
flutter analyze
flutter test
flutter build apk --debug
flutter build apk --release
```

Notes:
- Debug and release APK builds completed in this environment. During release compilation, Kotlin incremental cache warnings/errors were emitted because the pub cache (`C:`) and project (`G:`) are on different drive roots; Gradle finished and produced the APK. No signing config was added.

## Screenshots

Captured from the running HabitFlow app on an Android device:

### Dashboard
![HabitFlow Dashboard with habits and progress](docs/screenshots/dashboard.png)

### Add / Edit Habit
![HabitFlow Add Habit form](docs/screenshots/habit_form.png)

### History
![HabitFlow History calendar with completion indicators](docs/screenshots/history.png)

### Statistics
![HabitFlow Statistics with chart and habit performance](docs/screenshots/statistics.png)

### Settings
![HabitFlow Settings with theme and week-start preferences](docs/screenshots/settings.png)

## Development Progress

- [x] Day 1 - Project foundation, theme, routing, dashboard UI
- [x] Day 2 - Local database and habit CRUD
- [x] Day 3 - Daily/weekly completion tracking and streaks
- [x] Day 4 - Calendar/history, statistics, and settings
- [x] Day 5 - Polish, accessibility, testing, and release verification
