import 'package:drift/drift.dart';

import '../../../features/habits/data/tables/habits_table.dart';

/// A unique index enforces one completion per habit per calendar date and also
/// provides an index for `habitId` + `completedOn` lookups.
@TableIndex(
  name: 'habit_completions_habit_id_completed_on_unique',
  columns: {#habitId, #completedOn},
  unique: true,
)
@DataClassName('HabitCompletionRow')
class HabitCompletions extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get habitId =>
      integer().references(Habits, #id, onDelete: KeyAction.cascade)();
  DateTimeColumn get completedOn => dateTime()();
  DateTimeColumn get createdAt => dateTime()();
}
