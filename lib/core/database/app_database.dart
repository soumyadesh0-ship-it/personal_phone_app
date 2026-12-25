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
final List<int> _plaintextSqliteHeader =
    utf8.encode('SQLite format 3\u0000');

/// Encrypted Drift database backed by SQLite3MultipleCiphers (`sqlite3mc`).
@DriftDatabase(tables: [Entries, Workouts])
class AppDatabase extends _$AppDatabase {
  AppDatabase._(super.executor, {this.databaseFile});

  /// Creates an instance with a caller-supplied executor (for automated tests).
  AppDatabase.forTesting(super.executor, {this.databaseFile});

  final File? databaseFile;

  static const String _dbFileName = 'personal_phone_app.sqlite';

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
        },
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            await m.createTable(workouts);
          }
        },
      );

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
      throw const FormatException('Database encryption key must be 64 hex chars.');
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
      throw StateError('PRAGMA cipher returned no rows; sqlite3mc is inactive.');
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
