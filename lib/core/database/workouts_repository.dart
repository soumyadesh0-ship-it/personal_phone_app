import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import 'app_database.dart';

/// Standard workout activity types supported in M3.
const List<String> kWorkoutActivityTypes = [
  'Strength',
  'Cardio',
  'Flexibility',
  'Mobility',
  'Sports',
  'Walk',
  'Other',
];

/// Domain model representing a single logged workout session.
class WorkoutItem {
  const WorkoutItem({
    required this.id,
    required this.createdAt,
    required this.workoutDate,
    required this.name,
    required this.activityType,
    required this.durationMinutes,
    required this.notes,
  });

  final String id;
  final DateTime createdAt;
  final DateTime workoutDate;
  final String name;
  final String activityType;
  final int durationMinutes;
  final String notes;

  factory WorkoutItem.fromRow(Workout row) {
    return WorkoutItem(
      id: row.id,
      createdAt: row.createdAt,
      workoutDate: row.workoutDate,
      name: row.name,
      activityType: row.activityType,
      durationMinutes: row.durationMinutes,
      notes: row.notes,
    );
  }
}

/// Repository providing CRUD operations on the encrypted `workouts` table.
class WorkoutsRepository {
  WorkoutsRepository(this._db, {Uuid? uuid}) : _uuid = uuid ?? const Uuid();

  final AppDatabase _db;
  final Uuid _uuid;

  /// Streams all saved workouts ordered by session date (newest first).
  Stream<List<WorkoutItem>> watchAllWorkouts() {
    final query = _db.select(_db.workouts)
      ..orderBy([
        (t) => OrderingTerm.desc(t.workoutDate),
        (t) => OrderingTerm.desc(t.createdAt),
      ]);
    return query.watch().map(
          (rows) => rows.map(WorkoutItem.fromRow).toList(growable: false),
        );
  }

  /// Fetches all saved workouts ordered by session date (newest first).
  Future<List<WorkoutItem>> getAllWorkouts() async {
    final query = _db.select(_db.workouts)
      ..orderBy([
        (t) => OrderingTerm.desc(t.workoutDate),
        (t) => OrderingTerm.desc(t.createdAt),
      ]);
    final rows = await query.get();
    return rows.map(WorkoutItem.fromRow).toList(growable: false);
  }

  /// Fetches a single workout session by UUID, or `null` if missing.
  Future<WorkoutItem?> getWorkoutById(String id) async {
    final query = _db.select(_db.workouts)..where((t) => t.id.equals(id));
    final row = await query.getSingleOrNull();
    return row == null ? null : WorkoutItem.fromRow(row);
  }

  /// Creates and persists a new workout session with a generated UUID v4.
  Future<WorkoutItem> addWorkout({
    required String name,
    required String activityType,
    required DateTime workoutDate,
    required int durationMinutes,
    String notes = '',
    DateTime? createdAt,
  }) async {
    final cleanName = name.trim();
    if (cleanName.isEmpty) {
      throw ArgumentError('Workout name cannot be empty.');
    }
    if (durationMinutes <= 0) {
      throw ArgumentError('Duration must be greater than zero minutes.');
    }

    final cleanType = activityType.trim().isEmpty ? 'Other' : activityType.trim();
    final cleanNotes = notes.trim();
    final id = _uuid.v4();
    final timestamp = createdAt ?? DateTime.now();

    await _db.into(_db.workouts).insert(
          WorkoutsCompanion.insert(
            id: id,
            createdAt: timestamp,
            workoutDate: workoutDate,
            name: cleanName,
            activityType: cleanType,
            durationMinutes: durationMinutes,
            notes: Value(cleanNotes),
          ),
        );

    return WorkoutItem(
      id: id,
      createdAt: timestamp,
      workoutDate: workoutDate,
      name: cleanName,
      activityType: cleanType,
      durationMinutes: durationMinutes,
      notes: cleanNotes,
    );
  }

  /// Updates an existing workout session while preserving its UUID and createdAt.
  Future<WorkoutItem> updateWorkout({
    required WorkoutItem existing,
    required String name,
    required String activityType,
    required DateTime workoutDate,
    required int durationMinutes,
    String notes = '',
  }) async {
    final cleanName = name.trim();
    if (cleanName.isEmpty) {
      throw ArgumentError('Workout name cannot be empty.');
    }
    if (durationMinutes <= 0) {
      throw ArgumentError('Duration must be greater than zero minutes.');
    }

    final cleanType = activityType.trim().isEmpty ? 'Other' : activityType.trim();
    final cleanNotes = notes.trim();

    await (_db.update(_db.workouts)..where((t) => t.id.equals(existing.id)))
        .write(
      WorkoutsCompanion(
        name: Value(cleanName),
        activityType: Value(cleanType),
        workoutDate: Value(workoutDate),
        durationMinutes: Value(durationMinutes),
        notes: Value(cleanNotes),
      ),
    );

    return WorkoutItem(
      id: existing.id,
      createdAt: existing.createdAt,
      workoutDate: workoutDate,
      name: cleanName,
      activityType: cleanType,
      durationMinutes: durationMinutes,
      notes: cleanNotes,
    );
  }

  /// Permanently deletes the workout with [id]. Returns rows removed.
  Future<int> deleteWorkout(String id) {
    return (_db.delete(_db.workouts)..where((t) => t.id.equals(id))).go();
  }
}
