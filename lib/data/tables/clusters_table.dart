import 'package:drift/drift.dart';

/// Table for atlas clusters.
///
/// Clusters exist only to support atlas rendering.
/// They can be regenerated from entries.
/// Deleting all clusters must NOT lose diary content.
class Clusters extends Table {
  TextColumn get id => text()();
  TextColumn get label => text().nullable()();
  RealColumn get centroidX => real()();
  RealColumn get centroidY => real()();

  // Member IDs stored as JSON array
  TextColumn get memberIds => text().withDefault(const Constant('[]'))();

  // Style
  TextColumn get palette => text().withDefault(const Constant('neutral'))();
  TextColumn get regionType => text().withDefault(const Constant('island'))();

  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  // AI metadata
  BoolColumn get isAiGenerated =>
      boolean().withDefault(const Constant(false))();
  TextColumn get aiExplanation => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}
