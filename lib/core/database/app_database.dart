import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart' as raw_sqlite;

import 'db_key_service.dart';
import 'tables.dart';

part 'app_database.g.dart';

/// Plaintext SQLite files always start with this exact 16-byte magic header.
final List<int> _plaintextSqliteHeader = utf8.encode('SQLite format 3\u0000');

/// Encrypted Drift database backed by SQLite3MultipleCiphers (`sqlite3mc`).
@DriftDatabase(tables: [Entries, Workouts])
class AppDatabase extends _$AppDatabase {
  AppDatabase._(super.executor, {this.databaseFile});

  /// Creates an instance with a caller-supplied executor (for automated tests).
  AppDatabase.forTesting(super.executor, {this.databaseFile});

  final File? databaseFile;

  static const String _dbFileName = 'personal_phone_app.sqlite';

  @override
  int get schemaVersion => 11;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await _createM4Tables(m);
      await _createM4V4Tables(m);
      await _createM4V5Tables(m);
      await _createM4V6Tables(m);
      await _createM4V7Tables(m);
      await _createM4V8Tables(m);
      await _createM4V9Tables(m);
      await _createM4V10Tables(m);
      await _createV11Tables(m);
    },
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await m.createTable(workouts);
      }
      if (from < 3) {
        await _createM4Tables(m);
      }
      if (from < 4) {
        await _createM4V4Tables(m);
      }
      if (from < 5) {
        await _createM4V5Tables(m);
      }
      if (from < 6) {
        await _createM4V6Tables(m);
      }
      if (from < 7) {
        await _createM4V7Tables(m);
      }
      if (from < 8) {
        await _createM4V8Tables(m);
      }
      if (from < 9) {
        await _createM4V9Tables(m);
      }
      if (from < 10) {
        await _createM4V10Tables(m);
      }
      if (from < 11) {
        await _createV11Tables(m);
      }
    },
  );

  Future<void> _createM4Tables(Migrator m) async {
    await m.database.customStatement(
      '''CREATE TABLE daily_moods (
      id TEXT NOT NULL PRIMARY KEY, mood_date INTEGER NOT NULL,
      mood TEXT NOT NULL, notes TEXT NOT NULL DEFAULT '', updated_at INTEGER NOT NULL)''',
    );
    await m.database.customStatement(
      '''CREATE TABLE personal_activities (
      id TEXT NOT NULL PRIMARY KEY, name TEXT NOT NULL, category TEXT NOT NULL,
      description TEXT NOT NULL DEFAULT '', target_minutes INTEGER NOT NULL DEFAULT 20,
      goal_period TEXT NOT NULL DEFAULT 'daily', created_at INTEGER NOT NULL)''',
    );
    await m.database.customStatement('''CREATE TABLE activity_sessions (
      id TEXT NOT NULL PRIMARY KEY, activity_id TEXT NOT NULL, started_at INTEGER NOT NULL,
      ended_at INTEGER NULL, duration_seconds INTEGER NOT NULL DEFAULT 0,
      notes TEXT NOT NULL DEFAULT '')''');
  }

  Future<void> _createM4V4Tables(Migrator m) async {
    await m.database.customStatement('''CREATE TABLE expenses (
      id TEXT NOT NULL PRIMARY KEY,
      expense_date INTEGER NOT NULL,
      amount_minor INTEGER NOT NULL,
      description TEXT NOT NULL,
      category TEXT NOT NULL,
      kind TEXT NOT NULL,
      notes TEXT NOT NULL DEFAULT '',
      created_at INTEGER NOT NULL)''');
  }

  Future<void> _createM4V5Tables(Migrator m) async {
    await m.database.customStatement(
      'ALTER TABLE personal_activities ADD COLUMN is_favorite INTEGER NOT NULL DEFAULT 0',
    );
    const starters = <(String, String, String, int)>[
      (
        '11111111-1111-4111-8111-111111111111',
        'Drawing and sketching',
        'Creative',
        20,
      ),
      ('11111111-1111-4111-8111-111111111112', 'Digital art', 'Creative', 25),
      (
        '11111111-1111-4111-8111-111111111113',
        'Thumbnail creation',
        'Creative',
        25,
      ),
      (
        '11111111-1111-4111-8111-111111111114',
        'YouTube video editing',
        'Creative',
        30,
      ),
      (
        '11111111-1111-4111-8111-111111111115',
        'Instagram content creation',
        'Creative',
        20,
      ),
      (
        '11111111-1111-4111-8111-111111111116',
        'Graphic design practice',
        'Creative',
        25,
      ),
      (
        '22222222-2222-4222-8222-222222222221',
        'Learn an editing technique',
        'Learning',
        20,
      ),
      (
        '22222222-2222-4222-8222-222222222222',
        'Study design principles',
        'Learning',
        20,
      ),
      (
        '22222222-2222-4222-8222-222222222223',
        'Learn colour theory',
        'Learning',
        20,
      ),
      (
        '22222222-2222-4222-8222-222222222224',
        'Study psychology concepts',
        'Learning',
        20,
      ),
      (
        '22222222-2222-4222-8222-222222222225',
        'Read and learn something new',
        'Learning',
        20,
      ),
      ('33333333-3333-4333-8333-333333333331', 'Meditation', 'Wellbeing', 10),
      (
        '33333333-3333-4333-8333-333333333332',
        'Breathing exercises',
        'Wellbeing',
        5,
      ),
      ('33333333-3333-4333-8333-333333333333', 'Stretching', 'Wellbeing', 10),
      ('33333333-3333-4333-8333-333333333334', 'Walking', 'Wellbeing', 20),
      ('33333333-3333-4333-8333-333333333335', 'Relaxation', 'Wellbeing', 10),
    ];
    final now = DateTime.now().millisecondsSinceEpoch;
    for (final starter in starters) {
      await m.database.customStatement(
        'INSERT OR IGNORE INTO personal_activities(id,name,category,target_minutes,created_at,is_favorite) VALUES(?,?,?,?,?,0)',
        [starter.$1, starter.$2, starter.$3, starter.$4, now],
      );
    }
  }

  Future<void> _createM4V6Tables(Migrator m) async {
    await m.database.customStatement(
      '''CREATE TABLE workout_routines (
      id TEXT NOT NULL PRIMARY KEY, name TEXT NOT NULL,
      activity_type TEXT NOT NULL DEFAULT 'Strength', created_at INTEGER NOT NULL)''',
    );
    await m.database.customStatement(
      '''CREATE TABLE routine_exercises (
      id TEXT NOT NULL PRIMARY KEY, routine_id TEXT NOT NULL, name TEXT NOT NULL,
      set_count INTEGER NOT NULL DEFAULT 3, reps_per_set INTEGER NOT NULL DEFAULT 10,
      suggested_seconds INTEGER NOT NULL DEFAULT 60, position INTEGER NOT NULL DEFAULT 0)''',
    );
    const routineId = '44444444-4444-4444-8444-444444444444';
    await m.database.customStatement(
      'INSERT INTO workout_routines(id,name,activity_type,created_at) VALUES(?,?,?,?)',
      [
        routineId,
        'Quick strength',
        'Strength',
        DateTime.now().millisecondsSinceEpoch,
      ],
    );
    const exercises = <(String, String, int, int, int)>[
      ('55555555-5555-4555-8555-555555555551', 'Bodyweight squats', 3, 12, 60),
      ('55555555-5555-4555-8555-555555555552', 'Incline push-ups', 3, 10, 60),
      ('55555555-5555-4555-8555-555555555553', 'Reverse lunges', 3, 10, 60),
    ];
    for (var index = 0; index < exercises.length; index++) {
      final exercise = exercises[index];
      await m.database.customStatement(
        'INSERT INTO routine_exercises(id,routine_id,name,set_count,reps_per_set,suggested_seconds,position) VALUES(?,?,?,?,?,?,?)',
        [
          exercise.$1,
          routineId,
          exercise.$2,
          exercise.$3,
          exercise.$4,
          exercise.$5,
          index,
        ],
      );
    }
  }

  Future<void> _createM4V7Tables(Migrator m) async {
    await m.database.customStatement('''
      CREATE TABLE workout_session_drafts (
        routine_id TEXT NOT NULL PRIMARY KEY,
        started_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL,
        session_json TEXT NOT NULL
      )
    ''');
  }

  Future<void> _createM4V8Tables(Migrator m) async {
    await m.database.customStatement(
      'ALTER TABLE workout_routines ADD COLUMN sort_order INTEGER NOT NULL DEFAULT 0',
    );
    await m.database.customStatement('''
      UPDATE workout_routines SET sort_order = (
        SELECT COUNT(*) - 1 FROM workout_routines prior
        WHERE prior.created_at < workout_routines.created_at
          OR (prior.created_at = workout_routines.created_at AND prior.id <= workout_routines.id)
      )
    ''');
  }

  Future<void> _createM4V9Tables(Migrator m) async {
    await m.database.customStatement('''CREATE TABLE screen_time_limits (
      package_name TEXT NOT NULL PRIMARY KEY,
      app_name TEXT NOT NULL,
      daily_limit_minutes INTEGER NOT NULL,
      reminder_before_minutes INTEGER NOT NULL DEFAULT 15,
      remind_before INTEGER NOT NULL DEFAULT 1,
      remind_at_limit INTEGER NOT NULL DEFAULT 1,
      enabled INTEGER NOT NULL DEFAULT 1,
      created_at INTEGER NOT NULL)''');
  }

  Future<void> _createM4V10Tables(Migrator m) async {
    await m.database.customStatement(
      '''CREATE TABLE audio_transcription_status (
      entry_id TEXT NOT NULL PRIMARY KEY,
      status TEXT NOT NULL,
      updated_at INTEGER NOT NULL)''',
    );
  }

  Future<void> _createV11Tables(Migrator m) async {
    await m.database.customStatement('''CREATE TABLE IF NOT EXISTS planner_tasks (
      id TEXT NOT NULL PRIMARY KEY,
      title TEXT NOT NULL,
      track TEXT NOT NULL,
      category TEXT NOT NULL DEFAULT 'Study',
      estimate_min INTEGER NOT NULL DEFAULT 30,
      due_date INTEGER NULL,
      is_exam INTEGER NOT NULL DEFAULT 0,
      status TEXT NOT NULL DEFAULT 'planned',
      priority_order INTEGER NULL,
      created_at INTEGER NOT NULL)''');

    await m.database.customStatement('''CREATE TABLE IF NOT EXISTS planner_blocks (
      id TEXT NOT NULL PRIMARY KEY,
      task_id TEXT NULL,
      title TEXT NOT NULL,
      track TEXT NOT NULL,
      start_at INTEGER NOT NULL,
      end_at INTEGER NOT NULL,
      status TEXT NOT NULL DEFAULT 'planned',
      note TEXT NOT NULL DEFAULT '',
      calendar_event_id TEXT NULL,
      created_at INTEGER NOT NULL)''');

    await m.database.customStatement('''CREATE TABLE IF NOT EXISTS apna_modules (
      id TEXT NOT NULL PRIMARY KEY,
      track TEXT NOT NULL,
      title TEXT NOT NULL,
      status TEXT NOT NULL DEFAULT 'not_started',
      last_studied_at INTEGER NULL,
      is_mini_project INTEGER NOT NULL DEFAULT 0,
      project_link TEXT NOT NULL DEFAULT '',
      sort_order INTEGER NOT NULL DEFAULT 0,
      created_at INTEGER NOT NULL)''');

    await m.database.customStatement('''CREATE TABLE IF NOT EXISTS academic_subjects (
      id TEXT NOT NULL PRIMARY KEY,
      track TEXT NOT NULL,
      name TEXT NOT NULL,
      credits REAL NOT NULL DEFAULT 3,
      weightage REAL NOT NULL DEFAULT 0,
      exam_date INTEGER NULL,
      created_at INTEGER NOT NULL)''');

    await m.database.customStatement('''CREATE TABLE IF NOT EXISTS cgpa_semesters (
      id TEXT NOT NULL PRIMARY KEY,
      semester_label TEXT NOT NULL,
      credits REAL NOT NULL,
      sgpa REAL NOT NULL,
      is_completed INTEGER NOT NULL DEFAULT 1,
      sort_order INTEGER NOT NULL DEFAULT 0)''');

    await m.database.customStatement('''CREATE TABLE IF NOT EXISTS leetcode_entries (
      id TEXT NOT NULL PRIMARY KEY,
      problem_number INTEGER NULL,
      problem_name TEXT NOT NULL,
      topic TEXT NOT NULL,
      language TEXT NOT NULL,
      minutes_taken INTEGER NOT NULL,
      solved_without_help INTEGER NOT NULL DEFAULT 0,
      approach_note TEXT NOT NULL DEFAULT '',
      apna_module_id TEXT NULL,
      solved_at INTEGER NOT NULL,
      created_at INTEGER NOT NULL)''');

    await m.database.customStatement('''CREATE TABLE IF NOT EXISTS career_items (
      id TEXT NOT NULL PRIMARY KEY,
      kind TEXT NOT NULL,
      organiser TEXT NOT NULL,
      title TEXT NOT NULL,
      paid INTEGER NOT NULL DEFAULT 0,
      stipend TEXT NOT NULL DEFAULT '',
      cgpa_requirement REAL NULL,
      deadline INTEGER NULL,
      status TEXT NOT NULL DEFAULT 'saved',
      next_action TEXT NOT NULL DEFAULT '',
      follow_up_date INTEGER NULL,
      hackathon_official INTEGER NOT NULL DEFAULT 0,
      hackathon_multi_night INTEGER NOT NULL DEFAULT 0,
      hackathon_outcomes INTEGER NOT NULL DEFAULT 0,
      hackathon_continuable INTEGER NOT NULL DEFAULT 0,
      created_at INTEGER NOT NULL)''');

    await m.database.customStatement('''CREATE TABLE IF NOT EXISTS ideas_log (
      id TEXT NOT NULL PRIMARY KEY,
      problem TEXT NOT NULL,
      audience TEXT NOT NULL,
      track TEXT NOT NULL,
      score_real INTEGER NOT NULL DEFAULT 3,
      score_buildable INTEGER NOT NULL DEFAULT 3,
      score_reach INTEGER NOT NULL DEFAULT 3,
      status TEXT NOT NULL DEFAULT 'parked',
      created_at INTEGER NOT NULL)''');

    await m.database.customStatement('''CREATE TABLE IF NOT EXISTS projects_log (
      id TEXT NOT NULL PRIMARY KEY,
      name TEXT NOT NULL,
      track TEXT NOT NULL,
      status TEXT NOT NULL DEFAULT 'active',
      end_date INTEGER NULL,
      hours_logged REAL NOT NULL DEFAULT 0,
      parts_or_notes TEXT NOT NULL DEFAULT '',
      created_at INTEGER NOT NULL)''');

    await m.database.customStatement('''CREATE TABLE IF NOT EXISTS creative_logs (
      id TEXT NOT NULL PRIMARY KEY,
      platform TEXT NOT NULL,
      topic TEXT NOT NULL,
      post_date INTEGER NOT NULL,
      views_7d INTEGER NULL,
      outputs_count INTEGER NOT NULL DEFAULT 1,
      minutes_spent INTEGER NOT NULL DEFAULT 0,
      notes TEXT NOT NULL DEFAULT '',
      created_at INTEGER NOT NULL)''');

    await m.database.customStatement('''CREATE TABLE IF NOT EXISTS exercise_block_logs (
      id TEXT NOT NULL PRIMARY KEY,
      session_date TEXT NOT NULL,
      block_kind TEXT NOT NULL,
      status TEXT NOT NULL,
      pain_mode INTEGER NOT NULL DEFAULT 0,
      updated_at INTEGER NOT NULL)''');

    await m.database.customStatement('''CREATE TABLE IF NOT EXISTS monthly_fitness_tests (
      id TEXT NOT NULL PRIMARY KEY,
      test_date INTEGER NOT NULL,
      pushups INTEGER NOT NULL DEFAULT 0,
      front_split_left_cm REAL NOT NULL DEFAULT 0,
      front_split_right_cm REAL NOT NULL DEFAULT 0,
      handstand_wall_sec INTEGER NOT NULL DEFAULT 0,
      handstand_free_sec INTEGER NOT NULL DEFAULT 0,
      pike_pushups INTEGER NOT NULL DEFAULT 0,
      notes TEXT NOT NULL DEFAULT '')''');

    await m.database.customStatement('''CREATE TABLE IF NOT EXISTS entry_photos (
      id TEXT NOT NULL PRIMARY KEY,
      entry_id TEXT NOT NULL,
      photo_path TEXT NOT NULL,
      extracted_text TEXT NOT NULL DEFAULT '',
      created_at INTEGER NOT NULL)''');

    await m.database.customStatement('''CREATE TABLE IF NOT EXISTS app_settings_kv (
      key TEXT NOT NULL PRIMARY KEY,
      value TEXT NOT NULL)''');
  }

  /// Opens the encrypted database using the key stored in Android Keystore.
  ///
  /// Throws a [StateError] if `sqlite3mc` is not active or if unlocking fails,
  /// ensuring the app never silently falls back to unencrypted storage.
  static Future<AppDatabase> openEncrypted({DbKeyService? keyService}) async {
    final service = keyService ?? DbKeyService();
    final hexKey = await service.getOrCreateKey();

    final directory = await getApplicationDocumentsDirectory();
    final file = File(p.join(directory.path, _dbFileName));

    final executor = openEncryptedExecutor(file: file, hexKey: hexKey);
    final db = AppDatabase._(executor, databaseFile: file);

    // Force immediate connection setup so encryption errors surface on launch.
    await db.verifyEncryptionActive();
    return db;
  }

  /// Creates an encrypted [QueryExecutor] for [file] using [hexKey].
  static QueryExecutor openEncryptedExecutor({
    required File file,
    required String hexKey,
  }) {
    final hexPattern = RegExp(r'^[0-9a-f]{64}$');
    if (!hexPattern.hasMatch(hexKey)) {
      throw const FormatException(
        'Database encryption key must be 64 hex chars.',
      );
    }

    return NativeDatabase.createInBackground(
      file,
      setup: (raw_sqlite.Database rawDb) {
        // 1. Verify sqlite3mc is actually compiled in before touching data.
        final cipherRows = rawDb.select('PRAGMA cipher;');
        if (cipherRows.isEmpty) {
          throw StateError(
            'SQLite3MultipleCiphers is not active. Refusing to open an unencrypted database.',
          );
        }

        // 2. Apply SQLCipher v4-compatible cipher settings before PRAGMA key.
        rawDb.execute("PRAGMA cipher = 'sqlcipher';");
        rawDb.execute('PRAGMA legacy = 4;');

        // 3. Unlock (or initialize) the database with the 256-bit key.
        rawDb.execute("PRAGMA key = '$hexKey';");

        // 4. Force header read immediately so a wrong key fails fast.
        rawDb.select('SELECT count(*) FROM sqlite_master;');
      },
    );
  }

  /// Returns active cipher information if encryption support is verified.
  Future<EncryptionStatus> verifyEncryptionActive() async {
    final cipherRows = await customSelect('PRAGMA cipher;').get();
    if (cipherRows.isEmpty) {
      throw StateError(
        'PRAGMA cipher returned no rows; sqlite3mc is inactive.',
      );
    }
    final cipherName = cipherRows.first.data.values.first?.toString() ?? '';
    if (cipherName.isEmpty) {
      throw StateError('Active cipher name is empty; refusing unencrypted DB.');
    }

    final headerEncrypted = databaseFile != null
        ? await isFileEncrypted(databaseFile!)
        : null;

    return EncryptionStatus(
      cipherName: cipherName,
      fileHeaderEncrypted: headerEncrypted,
    );
  }

  /// Checks whether [file] exists, is non-empty, and does NOT contain the
  /// plaintext SQLite magic header `"SQLite format 3\0"`.
  static Future<bool> isFileEncrypted(File file) async {
    if (!await file.exists()) return false;
    final length = await file.length();
    if (length < _plaintextSqliteHeader.length) return false;

    final stream = file.openRead(0, _plaintextSqliteHeader.length);
    final header = <int>[];
    await for (final chunk in stream) {
      header.addAll(chunk);
    }
    if (header.length < _plaintextSqliteHeader.length) return false;

    for (var i = 0; i < _plaintextSqliteHeader.length; i++) {
      if (header[i] != _plaintextSqliteHeader[i]) {
        return true;
      }
    }
    return false;
  }
}

/// Diagnostic result returned by [AppDatabase.verifyEncryptionActive].
class EncryptionStatus {
  const EncryptionStatus({
    required this.cipherName,
    required this.fileHeaderEncrypted,
  });

  final String cipherName;
  final bool? fileHeaderEncrypted;
}
