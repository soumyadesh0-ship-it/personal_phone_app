import 'dart:io';

import '../../core/database/entries_repository.dart';
import 'voice_journal_service.dart';

/// Migrates legacy app-private recordings one at a time. Each original stays
/// in place until authenticated encryption and the database path update work.
class AudioStorageMigration {
  AudioStorageMigration(this._repository, this._voice);

  final EntriesRepository _repository;
  final VoiceJournalService _voice;

  Future<void> migrateLegacyRecordings() async {
    final entries = await _repository.getAllEntries();
    for (final entry in entries) {
      final path = entry.mediaPath;
      if (entry.type != 'audio' || path == null || path.endsWith('.enc')) {
        continue;
      }
      if (!await File(path).exists()) continue;
      try {
        final encryptedPath = await _voice.encrypt(path);
        if (encryptedPath == null) continue;
        await _repository.updateAudioPath(
          existing: entry,
          mediaPath: encryptedPath,
        );
        await _voice.deleteFile(path);
      } catch (_) {
        // Keep the legacy file and retry on a later app start.
      }
    }
  }
}
