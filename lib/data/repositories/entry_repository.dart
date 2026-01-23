import 'dart:convert';

import 'package:drift/drift.dart';

import '../../domain/entry.dart' as domain;
import '../../domain/filter.dart';
import '../db.dart';

/// Callback for when diary data changes (for backup triggers).
typedef OnDataChangedCallback = void Function();

/// Repository for diary entries.
///
/// Provides CRUD operations and converts between domain models and database rows.
class EntryRepository {
  final AppDatabase _db;
  final OnDataChangedCallback? _onDataChanged;

  EntryRepository(this._db, {OnDataChangedCallback? onDataChanged})
      : _onDataChanged = onDataChanged;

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
    _onDataChanged?.call();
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
    _onDataChanged?.call();
  }

  /// Deletes an entry by ID.
  Future<void> delete(String id) async {
    // Delete photos first
    await (_db.delete(_db.photos)..where((p) => p.entryId.equals(id))).go();
    // Delete entry
    await (_db.delete(_db.entries)..where((e) => e.id.equals(id))).go();
    _onDataChanged?.call();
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

  /// Batch fetches photos for multiple entries in a single query.
  Future<Map<String, List<Photo>>> _fetchPhotosForEntries(List<String> entryIds) async {
    if (entryIds.isEmpty) return {};

    final photos = await (_db.select(_db.photos)
      ..where((p) => p.entryId.isIn(entryIds)))
      .get();

    final photoMap = <String, List<Photo>>{};
    for (final photo in photos) {
      photoMap.putIfAbsent(photo.entryId, () => []).add(photo);
    }
    return photoMap;
  }

  /// Gets all entries, ordered by occurredAt descending.
  Future<List<domain.Entry>> getAll() async {
    final rows = await (_db.select(_db.entries)
          ..orderBy([(e) => OrderingTerm.desc(e.occurredAt)]))
        .get();

    // Batch fetch all photos in a single query
    final entryIds = rows.map((r) => r.id).toList();
    final photoMap = await _fetchPhotosForEntries(entryIds);

    return rows.map((row) => _fromRow(row, photoMap[row.id] ?? [])).toList();
  }

  /// Watches all entries as a stream, ordered by occurredAt descending.
  Stream<List<domain.Entry>> watchAll() {
    final query = _db.select(_db.entries)
      ..orderBy([(e) => OrderingTerm.desc(e.occurredAt)]);

    return query.watch().asyncMap((rows) async {
      // Batch fetch all photos in a single query
      final entryIds = rows.map((r) => r.id).toList();
      final photoMap = await _fetchPhotosForEntries(entryIds);

      return rows.map((row) => _fromRow(row, photoMap[row.id] ?? [])).toList();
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

    // Batch fetch all photos in a single query
    final entryIds = rows.map((r) => r.id).toList();
    final photoMap = await _fetchPhotosForEntries(entryIds);

    return rows.map((row) => _fromRow(row, photoMap[row.id] ?? [])).toList();
  }

  /// Full-text search on entries.
  Future<List<domain.Entry>> search(String query) async {
    final ids = await _db.searchEntries(query);
    if (ids.isEmpty) return [];

    // Batch fetch entries and photos
    final rows = await (_db.select(_db.entries)
          ..where((e) => e.id.isIn(ids))
          ..orderBy([(e) => OrderingTerm.desc(e.occurredAt)]))
        .get();

    final photoMap = await _fetchPhotosForEntries(ids);

    return rows.map((row) => _fromRow(row, photoMap[row.id] ?? [])).toList();
  }

  /// Gets entries matching filter criteria.
  Future<List<domain.Entry>> getFiltered(FilterCriteria filter) async {
    // Start with all entries or search results
    List<domain.Entry> entries;
    if (filter.searchQuery != null && filter.searchQuery!.isNotEmpty) {
      entries = await search(filter.searchQuery!);
    } else {
      entries = await getAll();
    }

    // Apply date range filter
    if (filter.dateRange != null) {
      entries = entries.where((e) {
        return filter.dateRange!.contains(e.occurredAt);
      }).toList();
    }

    // Apply mood area filter
    if (filter.moodArea != null) {
      entries = entries.where((e) {
        return filter.moodArea!.contains(e.mood.valence, e.mood.arousal);
      }).toList();
    }

    // Apply tag filter
    if (filter.tags.isNotEmpty) {
      entries = entries.where((e) {
        return filter.tags.any((tag) => e.tags.contains(tag));
      }).toList();
    }

    return entries;
  }

  /// Gets all public (non-personal) entries, ordered by occurredAt descending.
  /// Use this for widgets and other public surfaces.
  Future<List<domain.Entry>> getPublicEntries() async {
    final rows = await (_db.select(_db.entries)
          ..where((e) => e.isPersonal.equals(false))
          ..orderBy([(e) => OrderingTerm.desc(e.occurredAt)]))
        .get();

    final entryIds = rows.map((r) => r.id).toList();
    final photoMap = await _fetchPhotosForEntries(entryIds);

    return rows.map((row) => _fromRow(row, photoMap[row.id] ?? [])).toList();
  }

  /// Gets all unique tags used in entries.
  Future<List<String>> getAllTags() async {
    final rows = await _db.select(_db.entries).get();
    final tags = <String>{};
    for (final row in rows) {
      final entryTags = (jsonDecode(row.tags) as List).cast<String>();
      tags.addAll(entryTags);
    }
    final sorted = tags.toList()..sort();
    return sorted;
  }

  /// Gets entries for a specific month (for calendar view).
  Future<Map<int, List<domain.Entry>>> getEntriesByMonth(
      int year, int month) async {
    final start = DateTime(year, month, 1);
    final end = DateTime(year, month + 1, 1);
    final entries = await getByDateRange(start, end);

    final byDay = <int, List<domain.Entry>>{};
    for (final entry in entries) {
      final day = entry.occurredAt.day;
      byDay.putIfAbsent(day, () => []).add(entry);
    }
    return byDay;
  }

  /// Updates the atlas position for an entry.
  /// Pass null for x and y to clear the position.
  Future<void> updateAtlasPosition(
    String id, {
    required double? x,
    required double? y,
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
      embedding: Value(entry.embedding?.map((v) => v.toStringAsFixed(6)).join(',')),
      manualClusterOverride: Value(entry.manualClusterOverride),
      groupingExplanation: Value(
        entry.groupingExplanation != null
            ? jsonEncode(entry.groupingExplanation!.toJson())
            : null,
      ),
      isPersonal: Value(entry.isPersonal),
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

    // Parse embedding from comma-separated string
    List<double>? embedding;
    if (row.embedding != null && row.embedding!.isNotEmpty) {
      try {
        embedding = row.embedding!.split(',').map((s) => double.parse(s)).toList();
      } catch (_) {
        embedding = null;
      }
    }

    // Parse grouping explanation from JSON
    domain.GroupingExplanation? groupingExplanation;
    if (row.groupingExplanation != null && row.groupingExplanation!.isNotEmpty) {
      try {
        final json = jsonDecode(row.groupingExplanation!) as Map<String, dynamic>;
        groupingExplanation = domain.GroupingExplanation.fromJson(json);
      } catch (_) {
        groupingExplanation = null;
      }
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
      isPersonal: row.isPersonal,
      embedding: embedding,
      manualClusterOverride: row.manualClusterOverride,
      groupingExplanation: groupingExplanation,
    );
  }

  /// Updates the embedding for an entry.
  Future<void> updateEmbedding(String id, List<double>? embedding) async {
    await (_db.update(_db.entries)..where((e) => e.id.equals(id))).write(
      EntriesCompanion(
        embedding: Value(embedding?.map((v) => v.toStringAsFixed(6)).join(',')),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  /// Sets the manual cluster override flag for an entry.
  Future<void> setManualClusterOverride(String id, bool override) async {
    await (_db.update(_db.entries)..where((e) => e.id.equals(id))).write(
      EntriesCompanion(
        manualClusterOverride: Value(override),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  /// Updates the grouping explanation for an entry.
  Future<void> updateGroupingExplanation(
    String id,
    domain.GroupingExplanation? explanation,
  ) async {
    await (_db.update(_db.entries)..where((e) => e.id.equals(id))).write(
      EntriesCompanion(
        groupingExplanation: Value(
          explanation != null ? jsonEncode(explanation.toJson()) : null,
        ),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }
}
