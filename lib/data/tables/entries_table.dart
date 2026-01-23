import 'package:drift/drift.dart';

/// Table for diary entries.
///
/// Photos are stored in a separate table with a foreign key reference.
/// Atlas position fields (x, y, clusterId) are nullable as they are derived.
class Entries extends Table {
  TextColumn get id => text()();
  DateTimeColumn get occurredAt => dateTime()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  TextColumn get title => text().nullable()();
  TextColumn get body => text().nullable()();

  // Mood (valence-arousal model)
  RealColumn get moodValence => real()();
  RealColumn get moodArousal => real()();
  TextColumn get moodLabel => text().nullable()();

  // Tags and objects as JSON arrays
  TextColumn get tags => text().withDefault(const Constant('[]'))();
  TextColumn get objects => text().withDefault(const Constant('[]'))();

  // Symbol
  TextColumn get symbolType => text().withDefault(const Constant('glyph'))();
  TextColumn get symbolGlyphId => text().nullable()();
  TextColumn get symbolDoodleSvg => text().nullable()();

  // Atlas position (derived, nullable)
  RealColumn get atlasX => real().nullable()();
  RealColumn get atlasY => real().nullable()();
  TextColumn get clusterId => text().nullable()();

  // AI features
  /// Text embedding as comma-separated floats (null if not computed).
  TextColumn get embedding => text().nullable()();

  /// Whether the user manually assigned this entry to a cluster.
  /// If true, AI will not reassign it.
  BoolColumn get manualClusterOverride =>
      boolean().withDefault(const Constant(false))();

  /// JSON explaining why this entry was grouped (for explainability).
  /// Format: {"similar_entries": [...], "common_themes": [...], "reason": "..."}
  TextColumn get groupingExplanation => text().nullable()();

  // Privacy
  /// Whether this entry is personal/private.
  /// Personal entries are hidden from widgets and other public surfaces.
  BoolColumn get isPersonal =>
      boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}
