import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:personal_phone_app/core/database/app_database.dart';
import 'package:personal_phone_app/core/database/entries_repository.dart';
import 'package:personal_phone_app/core/database/local_backup_service.dart';

Future<Map<String, dynamic>> _snapshot(AppDatabase database) async {
  final rows = await database
      .customSelect(
        "SELECT name FROM sqlite_master WHERE type='table' AND name NOT LIKE 'sqlite_%' ORDER BY name",
      )
      .get();
  final tables = <String, dynamic>{};
  for (final row in rows) {
    final name = row.read<String>('name');
    final data = await database.customSelect('SELECT * FROM "$name"').get();
    tables[name] = data.map((record) => record.data).toList();
  }
  return {
    'formatVersion': 1,
    'schemaVersion': database.schemaVersion,
    'tables': tables,
  };
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'restore preserves IDs and record data from a validated snapshot',
    () async {
      final source = AppDatabase.forTesting(NativeDatabase.memory());
      final target = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(source.close);
      addTearDown(target.close);
      final sourceRepo = EntriesRepository(source);
      final targetRepo = EntriesRepository(target);
      await sourceRepo.addTextEntry(
        transcript: 'Backup record',
        createdAt: DateTime(2026, 1, 2),
        tags: ['Study'],
      );
      await targetRepo.addTextEntry(transcript: 'Current record');
      final snap = await _snapshot(source);
      final directory = await Directory.systemTemp.createTemp(
        'backup_restore_test_',
      );
      addTearDown(() => directory.delete(recursive: true));
      final file = File(
        '${directory.path}${Platform.pathSeparator}snapshot.json',
      )..writeAsStringSync(jsonEncode(snap));

      await LocalBackupService(
        target,
        platform: const _TestBackupPlatform(),
      ).restore(
        PreparedBackupRestore(
          stagePath: '',
          snapshotPath: file.path,
          schemaVersion: target.schemaVersion,
          audio: const {},
        ),
      );

      final restored = await targetRepo.getAllEntries();
      expect(restored, hasLength(1));
      expect(restored.single.transcript, 'Backup record');
      expect(restored.single.createdAt, DateTime(2026, 1, 2));
      expect(restored.single.tags, ['Study']);
    },
  );

  test('failed restore rolls back and keeps current records', () async {
    final database = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(database.close);
    final repository = EntriesRepository(database);
    await repository.addTextEntry(transcript: 'Keep this record');
    final snapshot = await _snapshot(database);
    (snapshot['tables'] as Map<String, dynamic>)['entries'] = [
      {'id': 'broken-row'},
    ];
    final directory = await Directory.systemTemp.createTemp(
      'backup_restore_rollback_',
    );
    addTearDown(() => directory.delete(recursive: true));
    final file = File('${directory.path}${Platform.pathSeparator}snapshot.json')
      ..writeAsStringSync(jsonEncode(snapshot));

    await expectLater(
      LocalBackupService(
        database,
        platform: const _TestBackupPlatform(),
      ).restore(
        PreparedBackupRestore(
          stagePath: '',
          snapshotPath: file.path,
          schemaVersion: database.schemaVersion,
          audio: const {},
        ),
      ),
      throwsA(anything),
    );

    expect(
      (await repository.getAllEntries()).single.transcript,
      'Keep this record',
    );
  });

  test(
    'restore rejects unsupported schema before touching current records',
    () async {
      final database = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(database.close);
      final repository = EntriesRepository(database);
      await repository.addTextEntry(transcript: 'Keep this too');
      final directory = await Directory.systemTemp.createTemp(
        'backup_restore_version_',
      );
      addTearDown(() => directory.delete(recursive: true));
      final file =
          File(
            '${directory.path}${Platform.pathSeparator}snapshot.json',
          )..writeAsStringSync(
            jsonEncode({'formatVersion': 1, 'schemaVersion': 1, 'tables': {}}),
          );

      await expectLater(
        LocalBackupService(
          database,
          platform: const _TestBackupPlatform(),
        ).restore(
          PreparedBackupRestore(
            stagePath: '',
            snapshotPath: file.path,
            schemaVersion: 1,
            audio: const {},
          ),
        ),
        throwsA(isA<FormatException>()),
      );
      expect(
        (await repository.getAllEntries()).single.transcript,
        'Keep this too',
      );
    },
  );
}

class _TestBackupPlatform implements BackupPlatform {
  const _TestBackupPlatform();

  @override
  Future<void> cancelAllUsageReminders() async {}

  @override
  Future<void> cleanupBackupStage(String stagePath) async {}

  @override
  Future<String?> protectRestoredAudio(String sourcePath, String targetPath) =>
      throw StateError('No audio is expected in this database restore test.');
}
