import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import 'app_database.dart';

class PreparedBackupRestore {
  const PreparedBackupRestore({
    required this.stagePath,
    required this.snapshotPath,
    required this.schemaVersion,
    required this.audio,
  });
  final String stagePath;
  final String snapshotPath;
  final int schemaVersion;
  final Map<String, String> audio;
}

class LocalBackupService {
  LocalBackupService(this.database);
  final AppDatabase database;
  static const MethodChannel _channel = MethodChannel(
    'personal_phone_app/usage_stats',
  );

  Future<void> createBackup(String password) async {
    _validatePassword(password);
    final dir = await getTemporaryDirectory();
    final snapshotFile = File(
      p.join(dir.path, 'ppa_snapshot_${const Uuid().v4()}.json'),
    );
    final audio = <Map<String, String>>[];
    try {
      final snapshot = await _readConsistentSnapshot();
      final entries =
          (snapshot['tables'] as Map<String, dynamic>)['entries']
              as List<dynamic>? ??
          const [];
      for (final raw in entries) {
        final row = raw as Map<String, dynamic>;
        if (row['type'] != 'audio') continue;
        final entryId = row['id'] as String;
        final path = row['media_path'] as String?;
        if (path == null || !await File(path).exists()) {
          throw StateError(
            'Recording $entryId is missing. No backup was created.',
          );
        }
        audio.add({'entryId': entryId, 'path': path});
        row['media_path'] = 'backup-audio:$entryId';
      }
      await snapshotFile.writeAsString(jsonEncode(snapshot), flush: true);
      await _channel.invokeMethod<bool>('backupExport', {
        'password': password,
        'snapshotPath': snapshotFile.path,
        'schemaVersion': database.schemaVersion,
        'audio': audio,
      });
    } finally {
      if (await snapshotFile.exists()) await snapshotFile.delete();
    }
  }

  Future<PreparedBackupRestore> prepareRestore(String password) async {
    _validatePassword(password);
    final result = await _channel.invokeMapMethod<Object?, Object?>(
      'backupImport',
      {'password': password},
    );
    if (result == null)
      throw const FormatException('The selected backup could not be read.');
    final stagePath = result['stagePath']! as String;
    try {
      final snapshotPath = result['snapshotPath']! as String;
      final schemaVersion = result['schemaVersion']! as int;
      if (schemaVersion != database.schemaVersion) {
        throw FormatException(
          'Backup database version $schemaVersion is not supported by this app version (${database.schemaVersion}).',
        );
      }
      final audioRaw = result['audio'] as Map<Object?, Object?>? ?? const {};
      final audio = {
        for (final entry in audioRaw.entries)
          entry.key! as String: entry.value! as String,
      };
      final parsed = jsonDecode(
        await File(snapshotPath).readAsString(),
      ) as Map<String, dynamic>;
      if (parsed['formatVersion'] != 1 ||
          parsed['schemaVersion'] != database.schemaVersion ||
          parsed['tables'] is! Map<String, dynamic>) {
        throw const FormatException(
          'Backup metadata is invalid or unsupported.',
        );
      }
      final tables = parsed['tables'] as Map<String, dynamic>;
      final databaseTables = await _tableNames();
      if (tables.keys.toSet().difference(databaseTables.toSet()).isNotEmpty ||
          databaseTables.toSet().difference(tables.keys.toSet()).isNotEmpty) {
        throw const FormatException(
          'Backup database tables do not match this app version.',
        );
      }
      final entryRows = (tables['entries'] as List<dynamic>? ?? const [])
          .cast<Map<String, dynamic>>();
      final audioIds = entryRows
          .where((row) => row['type'] == 'audio')
          .map((row) => row['id'] as String)
          .toSet();
      if (audioIds.length != audio.length ||
          !audioIds.containsAll(audio.keys)) {
        throw const FormatException('Backup audio references are incomplete.');
      }
      for (final id in audioIds) {
        final file = File(audio[id]!);
        if (!await file.exists())
          throw const FormatException(
            'A recording is missing from this backup.',
          );
      }
      return PreparedBackupRestore(
        stagePath: stagePath,
        snapshotPath: snapshotPath,
        schemaVersion: schemaVersion,
        audio: audio,
      );
    } catch (_) {
      await cleanup(
        PreparedBackupRestore(
          stagePath: stagePath,
          snapshotPath: '',
          schemaVersion: 0,
          audio: const {},
        ),
      );
      rethrow;
    }
  }

  Future<void> restore(PreparedBackupRestore backup) async {
    if (backup.schemaVersion != database.schemaVersion) {
      throw FormatException(
        'Backup database version ${backup.schemaVersion} is not supported.',
      );
    }
    final parsed = jsonDecode(
      await File(backup.snapshotPath).readAsString(),
    ) as Map<String, dynamic>;
    if (parsed['formatVersion'] != 1 ||
        parsed['schemaVersion'] != database.schemaVersion) {
      throw const FormatException('Backup metadata is invalid or unsupported.');
    }
    final tables = parsed['tables'] as Map<String, dynamic>;
    final restoredPaths = <String, String>{};
    var databaseCommitted = false;
    try {
      if (backup.audio.isNotEmpty) {
        final docs = await getApplicationDocumentsDirectory();
        await Directory(p.join(docs.path, 'voice')).create(recursive: true);
      }
      for (final entry in backup.audio.entries) {
        final docs = await getApplicationDocumentsDirectory();
        final audioDirectory = Directory(p.join(docs.path, 'voice'));
        final target = p.join(
          audioDirectory.path,
          'restored_${const Uuid().v4()}.m4a',
        );
        final protected = await _channel.invokeMethod<String>(
          'protectRestoredAudio',
          {'sourcePath': entry.value, 'targetPath': target},
        );
        if (protected == null || !await File(protected).exists())
          throw StateError('A restored recording could not be encrypted.');
        restoredPaths[entry.key] = protected;
      }
      final current = await _tableNames();
      if (current.toSet().difference(tables.keys.toSet()).isNotEmpty ||
          tables.keys.toSet().difference(current.toSet()).isNotEmpty) {
        throw const FormatException('Database schema changed during restore.');
      }
      await database.customStatement('PRAGMA foreign_keys=OFF');
      try {
        await database.transaction(() async {
          for (final table in current.reversed) {
            await database.customStatement('DELETE FROM ${_quote(table)}');
          }
          for (final table in current) {
            final rows = tables[table] as List<dynamic>;
            for (final raw in rows) {
              final row = Map<String, dynamic>.from(raw as Map);
              if (table == 'entries' && row['type'] == 'audio') {
                final id = row['id'] as String;
                final marker = row['media_path'] as String?;
                if (marker != 'backup-audio:$id' || restoredPaths[id] == null) {
                  throw const FormatException(
                    'An audio record does not match its restored file.',
                  );
                }
                row['media_path'] = restoredPaths[id];
              }
              final columns = row.keys.toList();
              final sql =
                  'INSERT INTO ${_quote(table)} (${columns.map(_quote).join(',')}) VALUES (${List.filled(columns.length, '?').join(',')})';
              await database.customStatement(
                sql,
                columns.map((key) => _decodeValue(row[key])).toList(),
              );
            }
          }
        });
        databaseCommitted = true;
        try {
          await _channel.invokeMethod<void>('cancelAllUsageReminders');
        } on PlatformException {
          // Native scheduler may not be present in database-only tests.
        } on MissingPluginException {
          // Restored screen-time rules are rescheduled when their screen opens.
        }
      } finally {
        await database.customStatement('PRAGMA foreign_keys=ON');
      }
    } catch (_) {
      if (!databaseCommitted) {
        for (final path in restoredPaths.values) {
          try {
            await File(path).delete();
          } catch (_) {}
        }
      }
      rethrow;
    }
  }

  Future<void> cleanup(PreparedBackupRestore backup) async {
    if (backup.stagePath.isNotEmpty) {
      await _channel.invokeMethod<void>('cleanupBackupStage', {
        'path': backup.stagePath,
      });
    }
  }

  Future<Map<String, dynamic>> _readConsistentSnapshot() async =>
      database.transaction(() async {
        final names = await _tableNames();
        final tables = <String, dynamic>{};
        for (final name in names) {
          final rows = await database
              .customSelect('SELECT * FROM ${_quote(name)}')
              .get();
          tables[name] = rows
              .map(
                (row) => {
                  for (final cell in row.data.entries)
                    cell.key: _encodeValue(cell.value),
                },
              )
              .toList();
        }
        return {
          'formatVersion': 1,
          'schemaVersion': database.schemaVersion,
          'tables': tables,
        };
      });

  Future<List<String>> _tableNames() async {
    final rows = await database
        .customSelect(
          "SELECT name FROM sqlite_master WHERE type='table' AND name NOT LIKE 'sqlite_%' ORDER BY name",
        )
        .get();
    return rows.map((row) => row.read<String>('name')).toList(growable: false);
  }

  static String _quote(String identifier) =>
      '"${identifier.replaceAll('"', '""')}"';
  static Object? _encodeValue(Object? value) =>
      value is Uint8List ? {'__backup_bytes': base64Encode(value)} : value;
  static Object? _decodeValue(Object? value) =>
      value is Map && value['__backup_bytes'] is String
      ? base64Decode(value['__backup_bytes'] as String)
      : value;
  static void _validatePassword(String password) {
    if (password.length < 10)
      throw ArgumentError('Use a backup password of at least 10 characters.');
  }
}
