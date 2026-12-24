import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:personal_phone_app/core/database/app_database.dart';
import 'package:personal_phone_app/core/database/db_key_service.dart';
import 'package:personal_phone_app/core/database/entries_repository.dart';

void main() {
  test('sqlite3mc encrypts database file on disk and persists 10+ entries',
      () async {
    final tempDir = await Directory.systemTemp.createTemp('ppa_enc_test_');
    final dbFile = File(p.join(tempDir.path, 'test_encrypted.sqlite'));
    final key = DbKeyService.generateSecureHexKey();
    final wrongKey = DbKeyService.generateSecureHexKey();

    try {
      // 1. Open encrypted DB, verify cipher active, save 12 entries.
      final db1 = AppDatabase.forTesting(
        AppDatabase.openEncryptedExecutor(file: dbFile, hexKey: key),
        databaseFile: dbFile,
      );
      final status = await db1.verifyEncryptionActive();
      expect(status.cipherName, isNotEmpty);

      final repo1 = EntriesRepository(db1);
      final savedIds = <String>[];
      for (var i = 1; i <= 12; i++) {
        final item = await repo1.addTextEntry(
          transcript: 'SECRET_JOURNAL_ENTRY_$i',
          tags: i.isEven ? const ['Study', 'Thoughts'] : const ['Health'],
          people: i == 1 ? const ['Aarav'] : const [],
          aiAllowed: i == 2,
          createdAt: DateTime(2026, 12, 24, 9, i),
        );
        savedIds.add(item.id);
      }

      expect(savedIds.toSet().length, 12);
      await db1.close();

      // 2. Verify raw bytes on disk are NOT plaintext SQLite and hide text.
      expect(await AppDatabase.isFileEncrypted(dbFile), isTrue);
      final rawBytes = await dbFile.readAsBytes();
      final needle = utf8.encode('SECRET_JOURNAL_ENTRY_1');
      expect(_containsSubsequence(rawBytes, needle), isFalse);

      // 3. Verify opening with the wrong key fails fast.
      final wrongDb = AppDatabase.forTesting(
        AppDatabase.openEncryptedExecutor(file: dbFile, hexKey: wrongKey),
        databaseFile: dbFile,
      );
      await expectLater(
        () => wrongDb.select(wrongDb.entries).get(),
        throwsA(anything),
      );
      await wrongDb.close();

      // 4. Reopen with the correct key and confirm all 12 entries persist.
      final db2 = AppDatabase.forTesting(
        AppDatabase.openEncryptedExecutor(file: dbFile, hexKey: key),
        databaseFile: dbFile,
      );
      final repo2 = EntriesRepository(db2);
      final loaded = await repo2.getAllEntries();
      expect(loaded.length, 12);
      expect(loaded.first.transcript, 'SECRET_JOURNAL_ENTRY_12');
      expect(loaded.last.people, ['Aarav']);
      expect(loaded.firstWhere((e) => e.transcript == 'SECRET_JOURNAL_ENTRY_2').aiAllowed, isTrue);

      // 5. Verify deletion persists.
      final deletedCount = await repo2.deleteEntry(savedIds.first);
      expect(deletedCount, 1);
      expect((await repo2.getAllEntries()).length, 11);
      await db2.close();
    } finally {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    }
  });
}

bool _containsSubsequence(List<int> haystack, List<int> needle) {
  if (needle.isEmpty || haystack.length < needle.length) return false;
  for (var i = 0; i <= haystack.length - needle.length; i++) {
    var matched = true;
    for (var j = 0; j < needle.length; j++) {
      if (haystack[i + j] != needle[j]) {
        matched = false;
        break;
      }
    }
    if (matched) return true;
  }
  return false;
}
