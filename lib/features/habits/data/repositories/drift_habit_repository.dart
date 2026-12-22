import 'package:drift/drift.dart';

import '../../../../core/database/app_database.dart';
import '../../domain/models/habit.dart' as domain;
import '../../domain/models/habit_frequency.dart';
import '../../domain/models/habit_input.dart';
import '../../domain/repositories/habit_repository.dart';

class DriftHabitRepository implements HabitRepository {
  DriftHabitRepository(this._db);

  final AppDatabase _db;

  @override
  Stream<List<domain.Habit>> watchHabits() {
    final query = _db.select(_db.habits)
      ..orderBy([
        (t) => OrderingTerm(expression: t.createdAt, mode: OrderingMode.desc),
        (t) => OrderingTerm(expression: t.id, mode: OrderingMode.desc),
      ]);
    return query.watch().map(
      (rows) => rows.map<domain.Habit>(_mapRow).toList(growable: false),
    );
  }

  @override
  Future<domain.Habit?> getHabitById(int id) async {
    final query = _db.select(_db.habits)..where((t) => t.id.equals(id));
    final row = await query.getSingleOrNull();
    return row == null ? null : _mapRow(row);
  }

  @override
  Future<int> createHabit(HabitInput input) async {
    _validate(input);
    final now = DateTime.now();
    return _db
        .into(_db.habits)
        .insert(
          HabitsCompanion.insert(
            title: input.normalizedTitle,
            description: Value(input.normalizedDescription),
            frequency: input.frequency.storageValue,
            color: input.color,
            iconKey: input.iconKey,
            createdAt: now,
            updatedAt: now,
          ),
        );
  }

  @override
  Future<void> updateHabit(int id, HabitInput input) async {
    _validate(input);
    final existing = await getHabitById(id);
    if (existing == null) {
      throw StateError('Habit not found.');
    }

    final statement = _db.update(_db.habits)..where((t) => t.id.equals(id));
    final updated = await statement.write(
      HabitsCompanion(
        title: Value(input.normalizedTitle),
        description: Value(input.normalizedDescription),
        frequency: Value(input.frequency.storageValue),
        color: Value(input.color),
        iconKey: Value(input.iconKey),
        updatedAt: Value(DateTime.now()),
      ),
    );

    if (updated == 0) {
      throw StateError('Habit not found.');
    }
  }

  @override
  Future<void> deleteHabit(int id) async {
    final statement = _db.delete(_db.habits)..where((t) => t.id.equals(id));
    final deleted = await statement.go();
    if (deleted == 0) {
      throw StateError('Habit not found.');
    }
  }

  void _validate(HabitInput input) {
    final titleError = input.validateTitle();
    if (titleError != null) throw ArgumentError(titleError);
    final descriptionError = input.validateDescription();
    if (descriptionError != null) throw ArgumentError(descriptionError);
  }

  domain.Habit _mapRow(HabitRow row) {
    return domain.Habit(
      id: row.id,
      title: row.title,
      description: row.description,
      frequency: HabitFrequencyX.fromStorage(row.frequency),
      color: row.color,
      iconKey: row.iconKey,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
    );
  }
}
