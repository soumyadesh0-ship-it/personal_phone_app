import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:personal_phone_app/core/database/app_database.dart';
import 'package:personal_phone_app/core/database/db_key_service.dart';
import 'package:personal_phone_app/core/database/entries_repository.dart';
import 'package:personal_phone_app/core/database/workouts_repository.dart';
import 'package:personal_phone_app/features/workout/workout_stats_service.dart';
import 'package:sqlite3/sqlite3.dart' as raw_sqlite;

void main() {
  test('migrates encrypted v1 database to v2 preserving existing M1 entries',
      () async {
    final tempDir = await Directory.systemTemp.createTemp('ppa_mig_test_');
    final dbFile = File(p.join(tempDir.path, 'legacy_v1.sqlite'));
    final key = DbKeyService.generateSecureHexKey();

    try {
      // Seed an encrypted schema-v1 database with ONLY the entries table.
      final rawDb = raw_sqlite.sqlite3.open(dbFile.path);
      rawDb.execute("PRAGMA cipher = 'sqlcipher';");
      rawDb.execute('PRAGMA legacy = 4;');
      rawDb.execute("PRAGMA key = '$key';");
      rawDb.execute('''
        CREATE TABLE entries (
          id TEXT NOT NULL PRIMARY KEY,
          created_at INTEGER NOT NULL,
          type TEXT NOT NULL,
          media_path TEXT,
          transcript TEXT NOT NULL,
          tags TEXT NOT NULL,
          people TEXT NOT NULL,
          ai_allowed INTEGER NOT NULL DEFAULT 0
        );
      ''');
      rawDb.execute('''
        INSERT INTO entries (id, created_at, type, transcript, tags, people, ai_allowed)
        VALUES ('m1-legacy-id', 1766600000, 'text', 'Preserved M1 entry', '["Study"]', '[]', 0);
      ''');
      rawDb.execute('PRAGMA user_version = 1;');
      rawDb.close();

      // Open with AppDatabase (schemaVersion 2) and verify safe migration.
      final db = AppDatabase.forTesting(
        AppDatabase.openEncryptedExecutor(file: dbFile, hexKey: key),
        databaseFile: dbFile,
      );
      final entriesRepo = EntriesRepository(db);
      final workoutsRepo = WorkoutsRepository(db);

      final entries = await entriesRepo.getAllEntries();
      expect(entries.length, 1);
      expect(entries.first.id, 'm1-legacy-id');
      expect(entries.first.transcript, 'Preserved M1 entry');

      // Update entry preserves UUID and createdAt.
      final updatedEntry = await entriesRepo.updateEntry(
        existing: entries.first,
        transcript: 'Edited M1 entry',
        tags: const ['Study', 'Thoughts'],
        people: const ['Maya'],
        aiAllowed: true,
      );
      expect(updatedEntry.id, 'm1-legacy-id');
      expect(updatedEntry.createdAt, entries.first.createdAt);
      expect(updatedEntry.transcript, 'Edited M1 entry');
      expect(updatedEntry.people, ['Maya']);

      // CRUD works on newly migrated workouts table.
      final now = DateTime(2026, 12, 25, 8, 30);
      final created = await workoutsRepo.addWorkout(
        name: 'Push-up session',
        activityType: 'Strength',
        workoutDate: now,
        durationMinutes: 30,
        notes: '3 sets felt solid',
        createdAt: now,
      );
      final fetched = await workoutsRepo.getWorkoutById(created.id);
      expect(fetched, isNotNull);
      expect(fetched!.name, 'Push-up session');

      final editedWorkout = await workoutsRepo.updateWorkout(
        existing: created,
        name: 'Push-up ladder',
        activityType: 'Strength',
        workoutDate: now,
        durationMinutes: 35,
        notes: 'Added core block',
      );
      expect(editedWorkout.durationMinutes, 35);

      await workoutsRepo.addWorkout(
        name: 'Evening walk',
        activityType: 'Walk',
        workoutDate: now.subtract(const Duration(days: 2)),
        durationMinutes: 25,
        createdAt: now,
      );

      final allWorkouts = await workoutsRepo.getAllWorkouts();
      expect(allWorkouts.length, 2);

      final stats = WorkoutStats.compute(allWorkouts, now: now);
      expect(stats.totalSessions, 2);
      expect(stats.totalMinutes, 60);
      expect(stats.todaySessions, 1);
      expect(stats.todayMinutes, 35);
      expect(stats.weeklySessions, 2);
      expect(stats.weeklyMinutes, 60);
      expect(stats.breakdown.first.activityType, 'Strength');

      final removed = await workoutsRepo.deleteWorkout(created.id);
      expect(removed, 1);
      expect((await workoutsRepo.getAllWorkouts()).length, 1);

      await db.close();
      expect(await AppDatabase.isFileEncrypted(dbFile), isTrue);
    } finally {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    }
  });
}
