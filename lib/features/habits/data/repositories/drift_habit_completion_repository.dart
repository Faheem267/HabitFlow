import 'package:drift/drift.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/utils/date_utils.dart';
import '../../domain/models/habit_completion.dart';
import '../../domain/repositories/habit_completion_repository.dart';

class DriftHabitCompletionRepository implements HabitCompletionRepository {
  DriftHabitCompletionRepository(this._db);

  final AppDatabase _db;

  @override
  Stream<List<HabitCompletion>> watchCompletions() {
    final query = _db.select(_db.habitCompletions)
      ..orderBy([
        (t) => OrderingTerm(expression: t.completedOn),
        (t) => OrderingTerm(expression: t.id),
      ]);
    return query.watch().map(
      (rows) => rows.map(_mapRow).toList(growable: false),
    );
  }

  @override
  Stream<List<HabitCompletion>> watchCompletionsForHabit(int habitId) {
    final query = _db.select(_db.habitCompletions)
      ..where((t) => t.habitId.equals(habitId))
      ..orderBy([
        (t) => OrderingTerm(expression: t.completedOn),
        (t) => OrderingTerm(expression: t.id),
      ]);
    return query.watch().map(
      (rows) => rows.map(_mapRow).toList(growable: false),
    );
  }

  @override
  Stream<List<HabitCompletion>> watchCompletionsForDate(DateTime date) {
    final query = _db.select(_db.habitCompletions)
      ..where((t) => t.completedOn.equals(AppDateUtils.normalizeDate(date)))
      ..orderBy([(t) => OrderingTerm(expression: t.id)]);
    return query.watch().map(
      (rows) => rows.map(_mapRow).toList(growable: false),
    );
  }

  @override
  Stream<List<HabitCompletion>> watchCompletionsForDateRange(
    DateTime start,
    DateTime end,
  ) {
    final from = AppDateUtils.normalizeDate(start);
    final to = AppDateUtils.normalizeDate(end);
    final exclusiveEnd = DateTime(to.year, to.month, to.day + 1);
    final query = _db.select(_db.habitCompletions)
      ..where(
        (t) =>
            t.completedOn.isBiggerOrEqualValue(from) &
            t.completedOn.isSmallerThanValue(exclusiveEnd),
      )
      ..orderBy([
        (t) => OrderingTerm(expression: t.completedOn),
        (t) => OrderingTerm(expression: t.id),
      ]);
    return query.watch().map(
      (rows) => rows.map(_mapRow).toList(growable: false),
    );
  }

  @override
  Future<void> completeHabit(int habitId, DateTime date) async {
    final completedOn = AppDateUtils.normalizeDate(date);
    await _db
        .into(_db.habitCompletions)
        .insert(
          HabitCompletionsCompanion.insert(
            habitId: habitId,
            completedOn: completedOn,
            createdAt: DateTime.now(),
          ),
          mode: InsertMode.insertOrIgnore,
        );
  }

  @override
  Future<void> undoCompletion(int habitId, DateTime date) async {
    final completedOn = AppDateUtils.normalizeDate(date);
    await (_db.delete(_db.habitCompletions)..where(
          (t) => t.habitId.equals(habitId) & t.completedOn.equals(completedOn),
        ))
        .go();
  }

  @override
  Future<bool> isCompleted(int habitId, DateTime date) async {
    final row =
        await (_db.select(_db.habitCompletions)
              ..where(
                (t) =>
                    t.habitId.equals(habitId) &
                    t.completedOn.equals(AppDateUtils.normalizeDate(date)),
              )
              ..limit(1))
            .getSingleOrNull();
    return row != null;
  }

  @override
  Future<bool> isCompletedInWeek(int habitId, DateTime date) async {
    final (start, end) = _weekBounds(date);
    final row =
        await (_db.select(_db.habitCompletions)
              ..where(
                (t) =>
                    t.habitId.equals(habitId) &
                    t.completedOn.isBiggerOrEqualValue(start) &
                    t.completedOn.isSmallerThanValue(end),
              )
              ..limit(1))
            .getSingleOrNull();
    return row != null;
  }

  @override
  Future<void> undoCompletionInWeek(int habitId, DateTime date) async {
    final (start, end) = _weekBounds(date);
    await (_db.delete(_db.habitCompletions)..where(
          (t) =>
              t.habitId.equals(habitId) &
              t.completedOn.isBiggerOrEqualValue(start) &
              t.completedOn.isSmallerThanValue(end),
        ))
        .go();
  }

  (DateTime, DateTime) _weekBounds(DateTime date) {
    final reference = AppDateUtils.normalizeDate(date);
    final start = AppDateUtils.startOfIsoWeek(reference);
    final end = DateTime(start.year, start.month, start.day + 7);
    return (start, end);
  }

  HabitCompletion _mapRow(HabitCompletionRow row) {
    return HabitCompletion(
      id: row.id,
      habitId: row.habitId,
      completedOn: row.completedOn,
      createdAt: row.createdAt,
    );
  }
}
