library;

import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:habitflow/core/database/app_database.dart';
import 'package:habitflow/core/utils/date_utils.dart';
import 'package:habitflow/features/habits/data/repositories/drift_habit_completion_repository.dart';
import 'package:habitflow/features/habits/data/repositories/drift_habit_repository.dart';
import 'package:habitflow/features/habits/domain/models/habit_frequency.dart';
import 'package:habitflow/features/habits/domain/models/habit_input.dart';

HabitInput _input({
  String title = 'Morning walk',
  HabitFrequency frequency = HabitFrequency.daily,
}) {
  return HabitInput(
    title: title,
    description: null,
    frequency: frequency,
    color: 0xFF2E7D66,
    iconKey: 'fitness',
  );
}

void main() {
  late AppDatabase database;
  late DriftHabitRepository habits;
  late DriftHabitCompletionRepository completions;

  setUp(() {
    database = AppDatabase(NativeDatabase.memory());
    habits = DriftHabitRepository(database);
    completions = DriftHabitCompletionRepository(database);
  });

  tearDown(() async {
    await database.close();
  });

  test('creates and reads a completion with normalized date', () async {
    final habitId = await habits.createHabit(_input());
    await completions.completeHabit(habitId, DateTime(2026, 12, 24, 18, 45));

    final list = await completions.watchCompletions().first;
    expect(list, hasLength(1));
    expect(list.single.habitId, habitId);
    expect(list.single.completedOn, DateTime(2026, 12, 24));
    expect(list.single.createdAt, isA<DateTime>());
    expect(
      await completions.isCompleted(habitId, DateTime(2026, 12, 24, 9)),
      isTrue,
    );
  });

  test('watches completion changes', () async {
    final habitId = await habits.createHabit(_input());
    final stream = completions.watchCompletionsForHabit(habitId);
    expect(await stream.first, isEmpty);

    await completions.completeHabit(habitId, DateTime(2026, 12, 24));
    expect(await stream.first, hasLength(1));

    await completions.undoCompletion(habitId, DateTime(2026, 12, 24));
    expect(await stream.first, isEmpty);
  });

  test('prevents duplicate completion on the same calendar date', () async {
    final habitId = await habits.createHabit(_input());
    await completions.completeHabit(habitId, DateTime(2026, 12, 24, 8));
    await completions.completeHabit(habitId, DateTime(2026, 12, 24, 20));

    final list = await completions.watchCompletions().first;
    expect(list, hasLength(1));
  });

  test('allows completions on different dates and watches by date', () async {
    final habitId = await habits.createHabit(_input());
    await completions.completeHabit(habitId, DateTime(2026, 12, 23));
    await completions.completeHabit(habitId, DateTime(2026, 12, 24));

    expect(await completions.watchCompletions().first, hasLength(2));
    expect(
      await completions
          .watchCompletionsForDate(DateTime(2026, 12, 24, 12))
          .first,
      hasLength(1),
    );
    expect(
      await completions.watchCompletionsForDate(DateTime(2026, 12, 22)).first,
      isEmpty,
    );
  });

  test(
    'watchCompletionsForDateRange is inclusive and ignores time of day',
    () async {
      final habitId = await habits.createHabit(_input());
      await completions.completeHabit(habitId, DateTime(2026, 11, 30, 23, 59));
      await completions.completeHabit(habitId, DateTime(2026, 12, 1, 0, 1));
      await completions.completeHabit(habitId, DateTime(2026, 12, 31, 22, 30));
      await completions.completeHabit(habitId, DateTime(2027, 1, 1, 0, 1));

      final result = await completions
          .watchCompletionsForDateRange(
            DateTime(2026, 12, 1, 14),
            DateTime(2026, 12, 31, 8),
          )
          .first;
      expect(result.map((entry) => entry.completedOn), [
        DateTime(2026, 12, 1),
        DateTime(2026, 12, 31),
      ]);
    },
  );

  test('deleting a habit cascades to its completions', () async {
    final habitId = await habits.createHabit(_input());
    await completions.completeHabit(habitId, DateTime(2026, 12, 23));
    await completions.completeHabit(habitId, DateTime(2026, 12, 24));
    expect(await completions.watchCompletions().first, hasLength(2));

    await habits.deleteHabit(habitId);
    expect(await completions.watchCompletions().first, isEmpty);
  });

  test('weekly completion lookup and undo work across the ISO week', () async {
    final habitId = await habits.createHabit(
      _input(frequency: HabitFrequency.weekly),
    );
    // Monday of the ISO week containing 2026-12-24.
    final monday = AppDateUtils.startOfIsoWeek(DateTime(2026, 12, 24));
    await completions.completeHabit(habitId, monday);

    expect(
      await completions.isCompletedInWeek(habitId, DateTime(2026, 12, 27)),
      isTrue,
    );
    expect(
      await completions.isCompletedInWeek(
        habitId,
        monday.add(const Duration(days: 7)),
      ),
      isFalse,
    );

    await completions.undoCompletionInWeek(habitId, DateTime(2026, 12, 27));
    expect(await completions.watchCompletions().first, isEmpty);
    expect(
      await completions.isCompletedInWeek(habitId, DateTime(2026, 12, 27)),
      isFalse,
    );
  });

  test('migration from schema version 1 preserves existing habits', () async {
    final tempDir = await Directory.systemTemp.createTemp(
      'habitflow_migration_',
    );
    final file = File('${tempDir.path}/habitflow.sqlite');
    AppDatabase? upgraded;
    NativeDatabase? legacy;

    try {
      legacy = NativeDatabase(file, enableMigrations: false);
      await legacy.ensureOpen(const _LegacySchemaUser());
      await legacy.runCustom('''
        CREATE TABLE IF NOT EXISTS "habits" (
          "id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
          "title" TEXT NOT NULL,
          "description" TEXT NULL,
          "frequency" TEXT NOT NULL,
          "color" INTEGER NOT NULL,
          "icon_key" TEXT NOT NULL,
          "created_at" INTEGER NOT NULL,
          "updated_at" INTEGER NOT NULL
        )
      ''');
      await legacy.runCustom('PRAGMA user_version = 1');
      final now = DateTime(2026, 1, 15, 10).millisecondsSinceEpoch;
      await legacy.runInsert(
        'INSERT INTO habits (title, description, frequency, color, icon_key, created_at, updated_at) '
        'VALUES (?, ?, ?, ?, ?, ?, ?)',
        [
          'Existing habit',
          'From Day 2',
          'daily',
          0xFF2E7D66,
          'fitness',
          now,
          now,
        ],
      );
      await legacy.close();
      legacy = null;

      // Close the in-memory database created in setUp to avoid drift's
      // multiple-database warning when opening the upgraded file database.
      await database.close();
      upgraded = AppDatabase(NativeDatabase(file));
      final rows = await upgraded.select(upgraded.habits).get();
      expect(rows, hasLength(1));
      expect(rows.single.title, 'Existing habit');
      expect(rows.single.description, 'From Day 2');
      expect(rows.single.frequency, 'daily');

      final version = await upgraded
          .customSelect('PRAGMA user_version;')
          .getSingle();
      expect(version.read<int>('user_version'), 2);

      final migratedCompletions = DriftHabitCompletionRepository(upgraded);
      await migratedCompletions.completeHabit(
        rows.single.id,
        DateTime(2026, 12, 24),
      );
      await migratedCompletions.completeHabit(
        rows.single.id,
        DateTime(2026, 12, 24, 20),
      );
      expect(await migratedCompletions.watchCompletions().first, hasLength(1));

      final indexes = await upgraded
          .customSelect("PRAGMA index_list('habit_completions');")
          .get();
      expect(
        indexes.any(
          (row) =>
              row.read<String>('name') ==
              'habit_completions_habit_id_completed_on_unique',
        ),
        isTrue,
      );
    } finally {
      await upgraded?.close();
      await legacy?.close();
      if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
    }
  });
}

class _LegacySchemaUser implements QueryExecutorUser {
  const _LegacySchemaUser();

  @override
  int get schemaVersion => 1;

  @override
  Future<void> beforeOpen(
    QueryExecutor executor,
    OpeningDetails details,
  ) async {}
}
