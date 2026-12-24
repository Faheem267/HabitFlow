import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import '../../features/habits/data/tables/habits_table.dart';
import 'tables/habit_completions_table.dart';

part 'app_database.g.dart';

@DriftDatabase(tables: [Habits, HabitCompletions])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _openConnection());

  AppDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
    },
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await m.createTable(habitCompletions);
        await m.createIndex(habitCompletionsHabitIdCompletedOnUnique);
      }
    },
    beforeOpen: (details) async {
      // SQLite disables foreign keys by default; enable them so deleting a
      // habit cascades to its completion history.
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

  static QueryExecutor _openConnection() {
    return driftDatabase(name: 'habitflow');
  }
}
