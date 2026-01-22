import 'dart:convert';

import 'package:drift/drift.dart';

import '../../domain/entry.dart' as domain;
import '../db.dart';

/// Repository for diary entries.
///
/// Provides CRUD operations and converts between domain models and database rows.
class EntryRepository {
  final AppDatabase _db;

  EntryRepository(this._db);

  /// Creates a new entry.
  Future<void> create(domain.Entry entry) async {
    await _db.into(_db.entries).insert(_toCompanion(entry));
    // Insert photos
    for (final photo in entry.photos) {
      await _db.into(_db.photos).insert(PhotosCompanion.insert(
            id: photo.id,
            entryId: entry.id,
            path: photo.path,
            thumbPath: photo.thumbPath,
            width: photo.width,
            height: photo.height,
            createdAt: DateTime.now(),
          ));
    }
  }

  /// Updates an existing entry.
  Future<void> update(domain.Entry entry) async {
    await (_db.update(_db.entries)..where((e) => e.id.equals(entry.id)))
        .write(_toCompanion(entry));

    // Update photos: delete all and re-insert
    await (_db.delete(_db.photos)..where((p) => p.entryId.equals(entry.id)))
        .go();
    for (final photo in entry.photos) {
      await _db.into(_db.photos).insert(PhotosCompanion.insert(
            id: photo.id,
            entryId: entry.id,
            path: photo.path,
            thumbPath: photo.thumbPath,
            width: photo.width,
            height: photo.height,
            createdAt: DateTime.now(),
          ));
    }
  }

  /// Deletes an entry by ID.
  Future<void> delete(String id) async {
    // Delete photos first
    await (_db.delete(_db.photos)..where((p) => p.entryId.equals(id))).go();
    // Delete entry
    await (_db.delete(_db.entries)..where((e) => e.id.equals(id))).go();
  }

  /// Gets an entry by ID.
  Future<domain.Entry?> getById(String id) async {
    final row = await (_db.select(_db.entries)..where((e) => e.id.equals(id)))
        .getSingleOrNull();
    if (row == null) return null;

    final photos = await (_db.select(_db.photos)
          ..where((p) => p.entryId.equals(id)))
        .get();

    return _fromRow(row, photos);
  }

  /// Gets all entries, ordered by occurredAt descending.
  Future<List<domain.Entry>> getAll() async {
    final rows = await (_db.select(_db.entries)
          ..orderBy([(e) => OrderingTerm.desc(e.occurredAt)]))
        .get();

    final entries = <domain.Entry>[];
    for (final row in rows) {
      final photos = await (_db.select(_db.photos)
            ..where((p) => p.entryId.equals(row.id)))
          .get();
      entries.add(_fromRow(row, photos));
    }
    return entries;
  }

  /// Watches all entries as a stream, ordered by occurredAt descending.
  Stream<List<domain.Entry>> watchAll() {
    final query = _db.select(_db.entries)
      ..orderBy([(e) => OrderingTerm.desc(e.occurredAt)]);

    return query.watch().asyncMap((rows) async {
      final entries = <domain.Entry>[];
      for (final row in rows) {
        final photos = await (_db.select(_db.photos)
              ..where((p) => p.entryId.equals(row.id)))
            .get();
        entries.add(_fromRow(row, photos));
      }
      return entries;
    });
  }

  /// Gets entries within a date range.
  Future<List<domain.Entry>> getByDateRange(DateTime start, DateTime end) async {
    final rows = await (_db.select(_db.entries)
          ..where((e) =>
              e.occurredAt.isBiggerOrEqualValue(start) &
              e.occurredAt.isSmallerOrEqualValue(end))
          ..orderBy([(e) => OrderingTerm.desc(e.occurredAt)]))
        .get();

    final entries = <domain.Entry>[];
    for (final row in rows) {
      final photos = await (_db.select(_db.photos)
            ..where((p) => p.entryId.equals(row.id)))
          .get();
      entries.add(_fromRow(row, photos));
    }
    return entries;
  }

  /// Full-text search on entries.
  Future<List<domain.Entry>> search(String query) async {
    final ids = await _db.searchEntries(query);
    final entries = <domain.Entry>[];
    for (final id in ids) {
      final entry = await getById(id);
      if (entry != null) entries.add(entry);
    }
    return entries;
  }

  /// Updates the atlas position for an entry.
  Future<void> updateAtlasPosition(
    String id, {
    required double x,
    required double y,
    String? clusterId,
  }) async {
    await (_db.update(_db.entries)..where((e) => e.id.equals(id))).write(
      EntriesCompanion(
        atlasX: Value(x),
        atlasY: Value(y),
        clusterId: Value(clusterId),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  /// Converts an Entry to a database companion.
  EntriesCompanion _toCompanion(domain.Entry entry) {
    return EntriesCompanion.insert(
      id: entry.id,
      occurredAt: entry.occurredAt,
      createdAt: entry.createdAt,
      updatedAt: entry.updatedAt,
      title: Value(entry.title),
      body: Value(entry.body),
      moodValence: entry.mood.valence,
      moodArousal: entry.mood.arousal,
      moodLabel: Value(entry.mood.label),
      tags: Value(jsonEncode(entry.tags)),
      objects: Value(jsonEncode(entry.objects)),
      symbolType: Value(entry.symbol.type == domain.SymbolType.glyph ? 'glyph' : 'doodle'),
      symbolGlyphId: Value(entry.symbol.glyphId),
      symbolDoodleSvg: Value(entry.symbol.doodleSvg),
      atlasX: Value(entry.atlasPosition?.x),
      atlasY: Value(entry.atlasPosition?.y),
      clusterId: Value(entry.atlasPosition?.clusterId),
    );
  }

  /// Converts a database row to an Entry.
  domain.Entry _fromRow(Entry row, List<Photo> photoRows) {
    final photos = photoRows
        .map((p) => domain.Photo(
              id: p.id,
              path: p.path,
              thumbPath: p.thumbPath,
              width: p.width,
              height: p.height,
            ))
        .toList();

    domain.AtlasPosition? atlasPosition;
    if (row.atlasX != null && row.atlasY != null) {
      atlasPosition = domain.AtlasPosition(
        x: row.atlasX!,
        y: row.atlasY!,
        clusterId: row.clusterId,
      );
    }

    return domain.Entry(
      id: row.id,
      occurredAt: row.occurredAt,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
      title: row.title,
      body: row.body,
      mood: domain.Mood(
        valence: row.moodValence,
        arousal: row.moodArousal,
        label: row.moodLabel,
      ),
      tags: (jsonDecode(row.tags) as List).cast<String>(),
      objects: (jsonDecode(row.objects) as List).cast<String>(),
      symbol: row.symbolType == 'glyph'
          ? domain.Symbol.glyph(row.symbolGlyphId)
          : domain.Symbol.doodle(row.symbolDoodleSvg),
      photos: photos,
      atlasPosition: atlasPosition,
    );
  }
}
