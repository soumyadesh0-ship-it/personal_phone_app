import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import 'app_database.dart';

/// Standard tag options defined in `docs/spec.md` section 8.1.
const List<String> kAllowedEntryTags = [
  'Health',
  'Career',
  'Study',
  'Personal',
  'Business',
  'Thoughts',
];

/// Domain model representing a single saved entry from the encrypted database.
class EntryItem {
  const EntryItem({
    required this.id,
    required this.createdAt,
    required this.type,
    required this.mediaPath,
    required this.transcript,
    required this.tags,
    required this.people,
    required this.aiAllowed,
  });

  final String id;
  final DateTime createdAt;
  final String type;
  final String? mediaPath;
  final String transcript;
  final List<String> tags;
  final List<String> people;
  final bool aiAllowed;

  factory EntryItem.fromRow(Entry row) {
    return EntryItem(
      id: row.id,
      createdAt: row.createdAt,
      type: row.type,
      mediaPath: row.mediaPath,
      transcript: row.transcript,
      tags: _decodeStringList(row.tags),
      people: _decodeStringList(row.people),
      aiAllowed: row.aiAllowed,
    );
  }

  static List<String> _decodeStringList(String rawJson) {
    if (rawJson.trim().isEmpty) return const [];
    final decoded = jsonDecode(rawJson);
    if (decoded is! List) return const [];
    return decoded.whereType<String>().toList(growable: false);
  }
}

/// Repository providing clean CRUD operations on the encrypted `entries` table.
class EntriesRepository {
  EntriesRepository(this._db, {Uuid? uuid}) : _uuid = uuid ?? const Uuid();

  final AppDatabase _db;
  final Uuid _uuid;

  /// Streams all saved entries ordered from newest to oldest.
  Stream<List<EntryItem>> watchAllEntries() {
    final query = _db.select(_db.entries)
      ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]);
    return query.watch().map(
      (rows) => rows.map(EntryItem.fromRow).toList(growable: false),
    );
  }

  /// Fetches all saved entries ordered from newest to oldest.
  Future<List<EntryItem>> getAllEntries() async {
    final query = _db.select(_db.entries)
      ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]);
    final rows = await query.get();
    return rows.map(EntryItem.fromRow).toList(growable: false);
  }

  /// Fetches a single entry by its UUID, or returns `null` if not found.
  Future<EntryItem?> getEntryById(String id) async {
    final query = _db.select(_db.entries)..where((t) => t.id.equals(id));
    final row = await query.getSingleOrNull();
    return row == null ? null : EntryItem.fromRow(row);
  }

  /// Saves a new text entry with a generated UUID v4 and returns it.
  Future<EntryItem> addTextEntry({
    required String transcript,
    List<String> tags = const [],
    List<String> people = const [],
    bool aiAllowed = false,
    DateTime? createdAt,
  }) async {
    final cleanTranscript = transcript.trim();
    if (cleanTranscript.isEmpty) {
      throw ArgumentError('Entry text cannot be empty.');
    }

    final cleanTags = tags
        .map((t) => t.trim())
        .where((t) => t.isNotEmpty)
        .toSet()
        .toList(growable: false);
    final cleanPeople = people
        .map((name) => name.trim())
        .where((name) => name.isNotEmpty)
        .toSet()
        .toList(growable: false);

    final id = _uuid.v4();
    final timestamp = createdAt ?? DateTime.now();

    await _db
        .into(_db.entries)
        .insert(
          EntriesCompanion.insert(
            id: id,
            createdAt: timestamp,
            type: 'text',
            mediaPath: const Value.absent(),
            transcript: cleanTranscript,
            tags: jsonEncode(cleanTags),
            people: jsonEncode(cleanPeople),
            aiAllowed: Value(aiAllowed),
          ),
        );

    return EntryItem(
      id: id,
      createdAt: timestamp,
      type: 'text',
      mediaPath: null,
      transcript: cleanTranscript,
      tags: cleanTags,
      people: cleanPeople,
      aiAllowed: aiAllowed,
    );
  }

  /// Saves a local voice note without uploading or moving its app-private file.
  Future<EntryItem> addAudioEntry({
    required String transcript,
    required String mediaPath,
    List<String> tags = const [],
    List<String> people = const [],
    DateTime? createdAt,
  }) async {
    final cleanTranscript = transcript.trim().isEmpty
        ? 'Voice note'
        : transcript.trim();
    final id = _uuid.v4();
    final timestamp = createdAt ?? DateTime.now();
    final cleanTags = tags
        .map((tag) => tag.trim())
        .where((tag) => tag.isNotEmpty)
        .toSet()
        .toList();
    final cleanPeople = people
        .map((name) => name.trim())
        .where((name) => name.isNotEmpty)
        .toSet()
        .toList();
    await _db
        .into(_db.entries)
        .insert(
          EntriesCompanion.insert(
            id: id,
            createdAt: timestamp,
            type: 'audio',
            mediaPath: Value(mediaPath),
            transcript: cleanTranscript,
            tags: jsonEncode(cleanTags),
            people: jsonEncode(cleanPeople),
            aiAllowed: const Value(false),
          ),
        );
    return EntryItem(
      id: id,
      createdAt: timestamp,
      type: 'audio',
      mediaPath: mediaPath,
      transcript: cleanTranscript,
      tags: cleanTags,
      people: cleanPeople,
      aiAllowed: false,
    );
  }

  /// Updates an existing entry while preserving its UUID, timestamp, and type.
  Future<EntryItem> updateEntry({
    required EntryItem existing,
    required String transcript,
    List<String> tags = const [],
    List<String> people = const [],
    bool aiAllowed = false,
  }) async {
    final cleanTranscript = transcript.trim();
    if (cleanTranscript.isEmpty) {
      throw ArgumentError('Entry text cannot be empty.');
    }

    final cleanTags = tags
        .map((t) => t.trim())
        .where((t) => t.isNotEmpty)
        .toSet()
        .toList(growable: false);
    final cleanPeople = people
        .map((name) => name.trim())
        .where((name) => name.isNotEmpty)
        .toSet()
        .toList(growable: false);

    await (_db.update(
      _db.entries,
    )..where((t) => t.id.equals(existing.id))).write(
      EntriesCompanion(
        transcript: Value(cleanTranscript),
        tags: Value(jsonEncode(cleanTags)),
        people: Value(jsonEncode(cleanPeople)),
        aiAllowed: Value(aiAllowed),
      ),
    );

    return EntryItem(
      id: existing.id,
      createdAt: existing.createdAt,
      type: existing.type,
      mediaPath: existing.mediaPath,
      transcript: cleanTranscript,
      tags: cleanTags,
      people: cleanPeople,
      aiAllowed: aiAllowed,
    );
  }

  /// Permanently deletes the entry with [id]. Returns the number of rows removed.
  Future<int> deleteEntry(String id) => _db.transaction(() async {
    await _db.customStatement(
      'DELETE FROM audio_transcription_status WHERE entry_id=?',
      [id],
    );
    return (_db.delete(_db.entries)..where((t) => t.id.equals(id))).go();
  });

  Future<EntryItem> updateAudioPath({
    required EntryItem existing,
    required String mediaPath,
  }) async {
    if (existing.type != 'audio') {
      throw ArgumentError('Only audio entries have a recording path.');
    }
    await (_db.update(_db.entries)..where((t) => t.id.equals(existing.id)))
        .write(EntriesCompanion(mediaPath: Value(mediaPath)));
    return EntryItem(
      id: existing.id,
      createdAt: existing.createdAt,
      type: existing.type,
      mediaPath: mediaPath,
      transcript: existing.transcript,
      tags: existing.tags,
      people: existing.people,
      aiAllowed: existing.aiAllowed,
    );
  }

  Future<void> setAudioTranscriptionStatus(
    String entryId,
    String status,
  ) async {
    const allowed = {
      'transcribing',
      'available',
      'unavailable',
      'failed',
      'no_speech',
    };
    if (!allowed.contains(status)) throw ArgumentError.value(status, 'status');
    await _db.customStatement(
      '''INSERT INTO audio_transcription_status(entry_id,status,updated_at) VALUES(?,?,?)
      ON CONFLICT(entry_id) DO UPDATE SET status=excluded.status,updated_at=excluded.updated_at''',
      [entryId, status, DateTime.now().millisecondsSinceEpoch],
    );
  }

  Future<String?> getAudioTranscriptionStatus(String entryId) async {
    final row = await _db
        .customSelect(
          'SELECT status FROM audio_transcription_status WHERE entry_id=?',
          variables: [Variable<String>(entryId)],
        )
        .getSingleOrNull();
    return row?.read<String>('status');
  }
}
