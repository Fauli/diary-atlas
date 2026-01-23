import 'dart:io';

import 'package:archive/archive.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../data/db.dart';
import 'integrity.dart';

/// Result of a backup restore operation.
class RestoreResult {
  final bool success;
  final String message;
  final int entriesRestored;
  final int photosRestored;
  final List<String> warnings;

  const RestoreResult({
    required this.success,
    required this.message,
    this.entriesRestored = 0,
    this.photosRestored = 0,
    this.warnings = const [],
  });

  factory RestoreResult.success({
    required int entries,
    required int photos,
    List<String> warnings = const [],
  }) {
    return RestoreResult(
      success: true,
      message: 'Restored $entries entries and $photos photos',
      entriesRestored: entries,
      photosRestored: photos,
      warnings: warnings,
    );
  }

  factory RestoreResult.failure(String message) {
    return RestoreResult(
      success: false,
      message: message,
    );
  }
}

/// Preview of what a merge operation would do.
class MergePreview {
  /// Entries that will be added (don't exist in current database).
  final int newEntries;

  /// Entries that exist in both backup and current database.
  final int conflictingEntries;

  /// Photos that will be added.
  final int newPhotos;

  /// Total entries in the backup.
  final int totalBackupEntries;

  /// IDs of entries that would be new.
  final List<String> newEntryIds;

  /// IDs of entries that conflict (exist in both).
  final List<String> conflictingEntryIds;

  const MergePreview({
    required this.newEntries,
    required this.conflictingEntries,
    required this.newPhotos,
    required this.totalBackupEntries,
    required this.newEntryIds,
    required this.conflictingEntryIds,
  });
}

/// Result of a merge operation.
class MergeResult {
  final bool success;
  final String message;
  final int entriesAdded;
  final int entriesUpdated;
  final int entriesSkipped;
  final int photosAdded;
  final List<String> warnings;

  const MergeResult({
    required this.success,
    required this.message,
    this.entriesAdded = 0,
    this.entriesUpdated = 0,
    this.entriesSkipped = 0,
    this.photosAdded = 0,
    this.warnings = const [],
  });

  factory MergeResult.success({
    required int added,
    required int updated,
    required int skipped,
    required int photos,
    List<String> warnings = const [],
  }) {
    final parts = <String>[];
    if (added > 0) parts.add('$added new entries');
    if (updated > 0) parts.add('$updated updated');
    if (skipped > 0) parts.add('$skipped skipped');
    if (photos > 0) parts.add('$photos photos');

    return MergeResult(
      success: true,
      message: parts.isEmpty ? 'Nothing to merge' : 'Merged: ${parts.join(", ")}',
      entriesAdded: added,
      entriesUpdated: updated,
      entriesSkipped: skipped,
      photosAdded: photos,
      warnings: warnings,
    );
  }

  factory MergeResult.failure(String message) {
    return MergeResult(
      success: false,
      message: message,
    );
  }
}

/// How to handle conflicting entries during merge.
enum MergeConflictStrategy {
  /// Skip entries that already exist (keep current).
  skipExisting,

  /// Overwrite existing entries with backup versions.
  overwriteExisting,

  /// Keep both by assigning new IDs to backup entries.
  keepBoth,
}

/// Imports diary data from a backup file.
///
/// Restores the database, photos, and other assets from a .mab file.
class BackupImporter {
  /// Validates a backup file without restoring it.
  ///
  /// Returns a [ValidationResult] indicating whether the backup is valid.
  static Future<ValidationResult> validateBackup(File backupFile) async {
    try {
      final bytes = await backupFile.readAsBytes();
      final archive = ZipDecoder().decodeBytes(bytes);

      // Find manifest
      final manifestFile = archive.findFile('manifest.json');
      if (manifestFile == null) {
        return ValidationResult.failure(['Missing manifest.json']);
      }

      final manifestJson = String.fromCharCodes(manifestFile.content as List<int>);
      final manifest = BackupManifest.parse(manifestJson);

      // Validate checksums
      final errors = <String>[];
      final warnings = <String>[];
      int validCount = 0;

      for (final entry in manifest.checksums.entries) {
        final file = archive.findFile(entry.key);
        if (file == null) {
          errors.add('Missing file: ${entry.key}');
          continue;
        }

        final actualChecksum = IntegrityChecker.computeBytesChecksum(
          file.content,
        );
        if (actualChecksum != entry.value) {
          errors.add('Checksum mismatch: ${entry.key}');
        } else {
          validCount++;
        }
      }

      if (errors.isNotEmpty) {
        return ValidationResult(
          isValid: false,
          errors: errors,
          warnings: warnings,
          validFileCount: validCount,
          totalFileCount: manifest.checksums.length,
        );
      }

      return ValidationResult(
        isValid: true,
        errors: const [],
        warnings: warnings,
        validFileCount: validCount,
        totalFileCount: manifest.checksums.length,
      );
    } catch (e) {
      return ValidationResult.failure(['Failed to read backup: $e']);
    }
  }

  /// Restores a backup, replacing the current diary.
  ///
  /// **Warning**: This will delete all existing data!
  static Future<RestoreResult> restoreBackup(File backupFile) async {
    try {
      // First validate
      final validation = await validateBackup(backupFile);
      if (!validation.isValid) {
        return RestoreResult.failure(
          'Backup validation failed: ${validation.errors.join(", ")}',
        );
      }

      final bytes = await backupFile.readAsBytes();
      final archive = ZipDecoder().decodeBytes(bytes);

      // Parse manifest
      final manifestFile = archive.findFile('manifest.json');
      final manifestJson = String.fromCharCodes(manifestFile!.content as List<int>);
      final manifest = BackupManifest.parse(manifestJson);

      final appDir = await getApplicationDocumentsDirectory();
      final warnings = <String>[];

      // 1. Close and replace database
      final dbFile = archive.findFile('db.sqlite');
      if (dbFile != null) {
        final dbPath = await getDatabasePath();

        // Delete existing database files
        final existingDb = File(dbPath);
        if (await existingDb.exists()) {
          await existingDb.delete();
        }
        final walFile = File('$dbPath-wal');
        if (await walFile.exists()) {
          await walFile.delete();
        }
        final shmFile = File('$dbPath-shm');
        if (await shmFile.exists()) {
          await shmFile.delete();
        }

        // Write new database
        await File(dbPath).writeAsBytes(dbFile.content as List<int>);
      } else {
        warnings.add('No database file in backup');
      }

      // 2. Restore photos
      int photosRestored = 0;
      final photosDir = Directory(p.join(appDir.path, 'photos'));
      if (await photosDir.exists()) {
        await photosDir.delete(recursive: true);
      }
      await photosDir.create(recursive: true);

      for (final file in archive.files) {
        if (file.isFile && file.name.startsWith('photos/')) {
          final outputPath = p.join(appDir.path, file.name);
          final outputFile = File(outputPath);
          await outputFile.parent.create(recursive: true);
          await outputFile.writeAsBytes(file.content as List<int>);
          photosRestored++;
        }
      }

      // 3. Restore thumbnails
      final thumbsDir = Directory(p.join(appDir.path, 'thumbs'));
      if (await thumbsDir.exists()) {
        await thumbsDir.delete(recursive: true);
      }
      await thumbsDir.create(recursive: true);

      for (final file in archive.files) {
        if (file.isFile && file.name.startsWith('thumbs/')) {
          final outputPath = p.join(appDir.path, file.name);
          final outputFile = File(outputPath);
          await outputFile.parent.create(recursive: true);
          await outputFile.writeAsBytes(file.content as List<int>);
        }
      }

      // 4. Restore doodles
      final doodlesDir = Directory(p.join(appDir.path, 'doodles'));
      if (await doodlesDir.exists()) {
        await doodlesDir.delete(recursive: true);
      }
      await doodlesDir.create(recursive: true);

      for (final file in archive.files) {
        if (file.isFile && file.name.startsWith('doodles/')) {
          final outputPath = p.join(appDir.path, file.name);
          final outputFile = File(outputPath);
          await outputFile.parent.create(recursive: true);
          await outputFile.writeAsBytes(file.content as List<int>);
        }
      }

      return RestoreResult.success(
        entries: manifest.entryCount,
        photos: photosRestored,
        warnings: warnings,
      );
    } catch (e) {
      return RestoreResult.failure('Restore failed: $e');
    }
  }

  /// Gets information about a backup file without restoring it.
  static Future<BackupManifest?> getBackupInfo(File backupFile) async {
    try {
      final bytes = await backupFile.readAsBytes();
      final archive = ZipDecoder().decodeBytes(bytes);

      final manifestFile = archive.findFile('manifest.json');
      if (manifestFile == null) return null;

      final manifestJson = String.fromCharCodes(manifestFile.content as List<int>);
      return BackupManifest.parse(manifestJson);
    } catch (e) {
      return null;
    }
  }

  /// Previews what a merge operation would do.
  ///
  /// Compares the backup against the current database to determine
  /// how many entries are new vs conflicting.
  static Future<MergePreview?> previewMerge(
    File backupFile,
    AppDatabase currentDb,
  ) async {
    try {
      // Validate backup first
      final validation = await validateBackup(backupFile);
      if (!validation.isValid) return null;

      final bytes = await backupFile.readAsBytes();
      final archive = ZipDecoder().decodeBytes(bytes);

      // Extract and open backup database temporarily
      final dbFile = archive.findFile('db.sqlite');
      if (dbFile == null) return null;

      final tempDir = await getTemporaryDirectory();
      final tempDbPath = p.join(tempDir.path, 'merge_preview_${DateTime.now().millisecondsSinceEpoch}.db');
      final tempDbFile = File(tempDbPath);
      await tempDbFile.writeAsBytes(dbFile.content as List<int>);

      try {
        // Get entry IDs from backup database
        final backupEntryIds = await _getEntryIdsFromDb(tempDbPath);

        // Get current entry IDs
        final currentEntries = await currentDb.select(currentDb.entries).get();
        final currentIds = currentEntries.map((e) => e.id).toSet();

        // Compare
        final newIds = backupEntryIds.where((id) => !currentIds.contains(id)).toList();
        final conflictIds = backupEntryIds.where((id) => currentIds.contains(id)).toList();

        // Count photos that would be new
        int newPhotos = 0;
        final appDir = await getApplicationDocumentsDirectory();
        for (final file in archive.files) {
          if (file.isFile && file.name.startsWith('photos/')) {
            final localPath = p.join(appDir.path, file.name);
            if (!await File(localPath).exists()) {
              newPhotos++;
            }
          }
        }

        return MergePreview(
          newEntries: newIds.length,
          conflictingEntries: conflictIds.length,
          newPhotos: newPhotos,
          totalBackupEntries: backupEntryIds.length,
          newEntryIds: newIds,
          conflictingEntryIds: conflictIds,
        );
      } finally {
        // Clean up temp database
        if (await tempDbFile.exists()) {
          await tempDbFile.delete();
        }
      }
    } catch (e) {
      return null;
    }
  }

  /// Reads entry IDs from a SQLite database file.
  static Future<List<String>> _getEntryIdsFromDb(String dbPath) async {
    final db = File(dbPath);
    if (!await db.exists()) return [];

    // Use raw SQLite to read IDs without drift
    // We'll use a simple approach: open as NativeDatabase
    final nativeDb = NativeDatabase(db);
    final executor = nativeDb;

    try {
      final results = await executor.runSelect('SELECT id FROM entries', []);
      return results.map((row) => row['id'] as String).toList();
    } finally {
      await executor.close();
    }
  }

  /// Merges a backup into the current database.
  ///
  /// Unlike restore, this preserves existing data and adds new entries.
  static Future<MergeResult> mergeBackup(
    File backupFile,
    AppDatabase currentDb, {
    MergeConflictStrategy conflictStrategy = MergeConflictStrategy.skipExisting,
  }) async {
    try {
      // Validate backup first
      final validation = await validateBackup(backupFile);
      if (!validation.isValid) {
        return MergeResult.failure(
          'Backup validation failed: ${validation.errors.join(", ")}',
        );
      }

      final bytes = await backupFile.readAsBytes();
      final archive = ZipDecoder().decodeBytes(bytes);

      // Extract backup database to temp location
      final dbFile = archive.findFile('db.sqlite');
      if (dbFile == null) {
        return MergeResult.failure('No database in backup');
      }

      final tempDir = await getTemporaryDirectory();
      final tempDbPath = p.join(tempDir.path, 'merge_${DateTime.now().millisecondsSinceEpoch}.db');
      final tempDbFile = File(tempDbPath);
      await tempDbFile.writeAsBytes(dbFile.content as List<int>);

      final warnings = <String>[];
      int entriesAdded = 0;
      int entriesUpdated = 0;
      int entriesSkipped = 0;
      int photosAdded = 0;

      try {
        // Get current entry IDs
        final currentEntries = await currentDb.select(currentDb.entries).get();
        final currentIds = currentEntries.map((e) => e.id).toSet();

        // Read entries from backup database
        final backupEntries = await _readEntriesFromDb(tempDbPath);
        final backupPhotos = await _readPhotosFromDb(tempDbPath);

        // Group photos by entry ID
        final photosByEntry = <String, List<Map<String, dynamic>>>{};
        for (final photo in backupPhotos) {
          final entryId = photo['entry_id'] as String;
          photosByEntry.putIfAbsent(entryId, () => []).add(photo);
        }

        final appDir = await getApplicationDocumentsDirectory();

        for (final backupEntry in backupEntries) {
          final entryId = backupEntry['id'] as String;
          final isConflict = currentIds.contains(entryId);

          if (isConflict) {
            switch (conflictStrategy) {
              case MergeConflictStrategy.skipExisting:
                entriesSkipped++;
                continue;

              case MergeConflictStrategy.overwriteExisting:
                // Delete existing entry and its photos
                await (currentDb.delete(currentDb.photos)
                      ..where((p) => p.entryId.equals(entryId)))
                    .go();
                await (currentDb.delete(currentDb.entries)
                      ..where((e) => e.id.equals(entryId)))
                    .go();
                entriesUpdated++;
                break;

              case MergeConflictStrategy.keepBoth:
                // Generate new ID for the backup entry
                final newId = '${entryId}_merged_${DateTime.now().millisecondsSinceEpoch}';
                backupEntry['id'] = newId;
                // Update photo references
                if (photosByEntry.containsKey(entryId)) {
                  for (final photo in photosByEntry[entryId]!) {
                    photo['entry_id'] = newId;
                  }
                  photosByEntry[newId] = photosByEntry.remove(entryId)!;
                }
                entriesAdded++;
                break;
            }
          } else {
            entriesAdded++;
          }

          // Insert the entry
          await currentDb.into(currentDb.entries).insert(
                _mapToEntriesCompanion(backupEntry),
                mode: InsertMode.insertOrReplace,
              );

          // Insert photos for this entry
          final entryPhotos = photosByEntry[backupEntry['id']] ?? [];
          for (final photo in entryPhotos) {
            await currentDb.into(currentDb.photos).insert(
                  _mapToPhotosCompanion(photo),
                  mode: InsertMode.insertOrReplace,
                );
          }
        }

        // Copy photo files that don't exist
        for (final file in archive.files) {
          if (file.isFile && file.name.startsWith('photos/')) {
            final localPath = p.join(appDir.path, file.name);
            final localFile = File(localPath);
            if (!await localFile.exists()) {
              await localFile.parent.create(recursive: true);
              await localFile.writeAsBytes(file.content as List<int>);
              photosAdded++;
            }
          }
        }

        // Copy thumbnail files
        for (final file in archive.files) {
          if (file.isFile && file.name.startsWith('thumbs/')) {
            final localPath = p.join(appDir.path, file.name);
            final localFile = File(localPath);
            if (!await localFile.exists()) {
              await localFile.parent.create(recursive: true);
              await localFile.writeAsBytes(file.content as List<int>);
            }
          }
        }

        // Copy doodle files
        for (final file in archive.files) {
          if (file.isFile && file.name.startsWith('doodles/')) {
            final localPath = p.join(appDir.path, file.name);
            final localFile = File(localPath);
            if (!await localFile.exists()) {
              await localFile.parent.create(recursive: true);
              await localFile.writeAsBytes(file.content as List<int>);
            }
          }
        }

        return MergeResult.success(
          added: entriesAdded,
          updated: entriesUpdated,
          skipped: entriesSkipped,
          photos: photosAdded,
          warnings: warnings,
        );
      } finally {
        // Clean up temp database
        if (await tempDbFile.exists()) {
          await tempDbFile.delete();
        }
      }
    } catch (e) {
      return MergeResult.failure('Merge failed: $e');
    }
  }

  /// Reads all entries from a SQLite database file.
  static Future<List<Map<String, dynamic>>> _readEntriesFromDb(String dbPath) async {
    final db = File(dbPath);
    if (!await db.exists()) return [];

    final nativeDb = NativeDatabase(db);
    final executor = nativeDb;

    try {
      final results = await executor.runSelect('SELECT * FROM entries', []);
      return results;
    } finally {
      await executor.close();
    }
  }

  /// Reads all photos from a SQLite database file.
  static Future<List<Map<String, dynamic>>> _readPhotosFromDb(String dbPath) async {
    final db = File(dbPath);
    if (!await db.exists()) return [];

    final nativeDb = NativeDatabase(db);
    final executor = nativeDb;

    try {
      final results = await executor.runSelect('SELECT * FROM photos', []);
      return results;
    } finally {
      await executor.close();
    }
  }

  /// Converts a map to EntriesCompanion for insertion.
  static EntriesCompanion _mapToEntriesCompanion(Map<String, dynamic> map) {
    return EntriesCompanion(
      id: Value(map['id'] as String),
      occurredAt: Value(DateTime.fromMillisecondsSinceEpoch(
        (map['occurred_at'] as int) * 1000,
      )),
      createdAt: Value(DateTime.fromMillisecondsSinceEpoch(
        (map['created_at'] as int) * 1000,
      )),
      updatedAt: Value(DateTime.fromMillisecondsSinceEpoch(
        (map['updated_at'] as int) * 1000,
      )),
      title: Value(map['title'] as String?),
      body: Value(map['body'] as String?),
      moodValence: Value(map['mood_valence'] as double),
      moodArousal: Value(map['mood_arousal'] as double),
      moodLabel: Value(map['mood_label'] as String?),
      tags: Value(map['tags'] as String? ?? '[]'),
      objects: Value(map['objects'] as String? ?? '[]'),
      symbolType: Value(map['symbol_type'] as String? ?? 'glyph'),
      symbolGlyphId: Value(map['symbol_glyph_id'] as String?),
      symbolDoodleSvg: Value(map['symbol_doodle_svg'] as String?),
      atlasX: Value(map['atlas_x'] as double?),
      atlasY: Value(map['atlas_y'] as double?),
      clusterId: Value(map['cluster_id'] as String?),
      embedding: Value(map['embedding'] as String?),
      manualClusterOverride: Value((map['manual_cluster_override'] as int?) == 1),
      groupingExplanation: Value(map['grouping_explanation'] as String?),
    );
  }

  /// Converts a map to PhotosCompanion for insertion.
  static PhotosCompanion _mapToPhotosCompanion(Map<String, dynamic> map) {
    return PhotosCompanion(
      id: Value(map['id'] as String),
      entryId: Value(map['entry_id'] as String),
      path: Value(map['path'] as String),
      thumbPath: Value(map['thumb_path'] as String),
      width: Value(map['width'] as int),
      height: Value(map['height'] as int),
      createdAt: Value(DateTime.fromMillisecondsSinceEpoch(
        (map['created_at'] as int) * 1000,
      )),
    );
  }
}
