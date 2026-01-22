import 'package:drift/drift.dart';

/// Table for photos attached to entries.
///
/// Photos are always copied into app storage (never rely on external paths).
/// Thumbnails are generated immediately on import.
class Photos extends Table {
  TextColumn get id => text()();
  TextColumn get entryId => text()();
  TextColumn get path => text()();
  TextColumn get thumbPath => text()();
  IntColumn get width => integer()();
  IntColumn get height => integer()();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}
