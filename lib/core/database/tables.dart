import 'package:drift/drift.dart';

/// Drift table definition matching `docs/spec.md` section 12:
/// Entry: id, created_at, type, media_path, transcript, tags, people (local), ai_allowed.
class Entries extends Table {
  @override
  String get tableName => 'entries';

  TextColumn get id => text()();

  DateTimeColumn get createdAt => dateTime().named('created_at')();

  TextColumn get type => text()();

  TextColumn get mediaPath => text().nullable().named('media_path')();

  TextColumn get transcript => text()();

  /// JSON-encoded list of confirmed tag names.
  TextColumn get tags => text()();

  /// JSON-encoded list of mentioned people. Stays local on the phone.
  TextColumn get people => text()();

  BoolColumn get aiAllowed =>
      boolean().named('ai_allowed').withDefault(const Constant(false))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}
