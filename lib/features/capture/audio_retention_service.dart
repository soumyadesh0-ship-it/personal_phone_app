import 'dart:io';

import '../../core/database/entries_repository.dart';

/// Deletes raw voice audio files older than 30 days while keeping transcripts
/// in the encrypted database (`docs/spec.md` §8.1).
class AudioRetentionService {
  AudioRetentionService(this._entriesRepository);

  final EntriesRepository _entriesRepository;

  static const Duration defaultRetention = Duration(days: 30);

  Future<int> cleanupExpiredAudio({
    DateTime? now,
    Duration retention = defaultRetention,
  }) async {
    final cutoff = (now ?? DateTime.now()).subtract(retention);
    final entries = await _entriesRepository.getAllEntries();
    var deleted = 0;

    for (final entry in entries) {
      if (entry.type != 'audio' && entry.type != 'voice') continue;
      if (!entry.createdAt.isBefore(cutoff)) continue;
      final path = entry.mediaPath;
      if (path == null || path.isEmpty) continue;

      final file = File(path);
      if (await file.exists()) {
        await file.delete();
        deleted++;
      }
    }
    return deleted;
  }
}
