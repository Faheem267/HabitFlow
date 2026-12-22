import 'package:drift/drift.dart';

@DataClassName('HabitRow')
class Habits extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text().withLength(min: 1, max: 80)();
  TextColumn get description =>
      text().nullable().withLength(min: 0, max: 300)();
  TextColumn get frequency => text()();
  IntColumn get color => integer()();
  TextColumn get iconKey => text()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
}
