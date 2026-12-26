import 'package:drift/drift.dart';

/// Drift table definition matching `docs/spec.md` section 12:
/// Entry: id, created_at, type, media_path, transcript, tags, people (local), ai_allowed.
class Entries extends Table {
  @override
  String get tableName => 'entries';

  TextColumn get id => text()();

  DateTimeColumn get createdAt => dateTime().named('created_at')();

  TextColumn get type => text()();

  TextColumn get mediaPath => text().nullable().named('media_path')();

  TextColumn get transcript => text()();

  /// JSON-encoded list of confirmed tag names.
  TextColumn get tags => text()();

  /// JSON-encoded list of mentioned people. Stays local on the phone.
  TextColumn get people => text()();

  BoolColumn get aiAllowed =>
      boolean().named('ai_allowed').withDefault(const Constant(false))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Drift table storing logged workout sessions (added safely in schema v2).
class Workouts extends Table {
  @override
  String get tableName => 'workouts';

  TextColumn get id => text()();

  DateTimeColumn get createdAt => dateTime().named('created_at')();

  DateTimeColumn get workoutDate => dateTime().named('workout_date')();

  TextColumn get name => text()();

  TextColumn get activityType => text().named('activity_type')();

  IntColumn get durationMinutes => integer().named('duration_minutes')();

  TextColumn get notes => text().withDefault(const Constant(''))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class DailyMoods extends Table {
  @override
  String get tableName => 'daily_moods';
  TextColumn get id => text()();
  DateTimeColumn get moodDate => dateTime().named('mood_date')();
  TextColumn get mood => text()();
  TextColumn get notes => text().withDefault(const Constant(''))();
  DateTimeColumn get updatedAt => dateTime().named('updated_at')();
  @override
  Set<Column<Object>> get primaryKey => {id};
}

class PersonalActivities extends Table {
  @override
  String get tableName => 'personal_activities';
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get category => text()();
  TextColumn get description => text().withDefault(const Constant(''))();
  IntColumn get targetMinutes => integer().withDefault(const Constant(20))();
  TextColumn get goalPeriod => text().withDefault(const Constant('daily'))();
  BoolColumn get isFavorite =>
      boolean().named('is_favorite').withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime().named('created_at')();
  @override
  Set<Column<Object>> get primaryKey => {id};
}

class ActivitySessions extends Table {
  @override
  String get tableName => 'activity_sessions';
  TextColumn get id => text()();
  TextColumn get activityId => text().named('activity_id')();
  DateTimeColumn get startedAt => dateTime().named('started_at')();
  DateTimeColumn get endedAt => dateTime().nullable().named('ended_at')();
  IntColumn get durationSeconds =>
      integer().withDefault(const Constant(0)).named('duration_seconds')();
  TextColumn get notes => text().withDefault(const Constant(''))();
  @override
  Set<Column<Object>> get primaryKey => {id};
}

class Expenses extends Table {
  @override
  String get tableName => 'expenses';
  TextColumn get id => text()();
  DateTimeColumn get expenseDate => dateTime().named('expense_date')();
  IntColumn get amountMinor => integer().named('amount_minor')();
  TextColumn get description => text()();
  TextColumn get category => text()();
  TextColumn get kind => text()();
  TextColumn get notes => text().withDefault(const Constant(''))();
  DateTimeColumn get createdAt => dateTime().named('created_at')();
  @override
  Set<Column<Object>> get primaryKey => {id};
}

class WorkoutRoutines extends Table {
  @override
  String get tableName => 'workout_routines';
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get activityType =>
      text().named('activity_type').withDefault(const Constant('Strength'))();
  DateTimeColumn get createdAt => dateTime().named('created_at')();
  @override
  Set<Column<Object>> get primaryKey => {id};
}

class RoutineExercises extends Table {
  @override
  String get tableName => 'routine_exercises';
  TextColumn get id => text()();
  TextColumn get routineId => text().named('routine_id')();
  TextColumn get name => text()();
  IntColumn get setCount =>
      integer().named('set_count').withDefault(const Constant(3))();
  IntColumn get repsPerSet =>
      integer().named('reps_per_set').withDefault(const Constant(10))();
  IntColumn get suggestedSeconds =>
      integer().named('suggested_seconds').withDefault(const Constant(60))();
  IntColumn get position => integer().withDefault(const Constant(0))();
  @override
  Set<Column<Object>> get primaryKey => {id};
}
