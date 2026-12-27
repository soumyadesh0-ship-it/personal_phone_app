import 'dart:io';

import 'package:drift/drift.dart' show Variable;
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:personal_phone_app/core/database/app_database.dart';
import 'package:personal_phone_app/core/database/db_key_service.dart';
import 'package:personal_phone_app/core/database/entries_repository.dart';
import 'package:personal_phone_app/core/database/workouts_repository.dart';
import 'package:personal_phone_app/features/workout/workout_stats_service.dart';
import 'package:sqlite3/sqlite3.dart' as raw_sqlite;

void main() {
  test(
    'migrates encrypted v1 database to v8 preserving existing records',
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

        // Open with the current AppDatabase schema and verify safe migration.
        final db = AppDatabase.forTesting(
          AppDatabase.openEncryptedExecutor(file: dbFile, hexKey: key),
          databaseFile: dbFile,
        );
        final entriesRepo = EntriesRepository(db);
        final workoutsRepo = WorkoutsRepository(db);

        final tables = await db
            .customSelect("SELECT name FROM sqlite_master WHERE type='table'")
            .get();
        final tableNames = tables
            .map((row) => row.read<String>('name'))
            .toSet();
        expect(
          tableNames,
          containsAll([
            'entries',
            'workouts',
            'daily_moods',
            'personal_activities',
            'activity_sessions',
            'expenses',
            'workout_routines',
            'routine_exercises',
            'workout_session_drafts',
          ]),
        );
        final routineColumns = await db
            .customSelect('PRAGMA table_info(workout_routines)')
            .get();
        expect(
          routineColumns.map((row) => row.read<String>('name')),
          contains('sort_order'),
        );
        final activityCount = await db
            .customSelect('SELECT COUNT(*) AS total FROM personal_activities')
            .getSingle();
        expect(activityCount.read<int>('total'), 16);
        final activityColumns = await db
            .customSelect('PRAGMA table_info(personal_activities)')
            .get();
        expect(
          activityColumns.map((row) => row.read<String>('name')),
          contains('is_favorite'),
        );
        final starterCount = await db
            .customSelect('SELECT COUNT(*) AS count FROM personal_activities')
            .getSingle();
        expect(starterCount.read<int>('count'), 16);
        final favoriteColumn = await db
            .customSelect('PRAGMA table_info(personal_activities)')
            .get();
        expect(
          favoriteColumn.map((row) => row.read<String>('name')),
          contains('is_favorite'),
        );
        await db.customStatement(
          'INSERT INTO daily_moods(id,mood_date,mood,notes,updated_at) VALUES(?,?,?,?,?)',
          ['mood-test-id', 1798243200000, 'Calm', 'Test note', 1798243200000],
        );
        final savedMood = await db
            .customSelect(
              'SELECT mood, notes FROM daily_moods WHERE id = ?',
              variables: [Variable<String>('mood-test-id')],
            )
            .getSingle();
        expect(savedMood.read<String>('mood'), 'Calm');
        expect(savedMood.read<String>('notes'), 'Test note');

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
    },
  );
}
