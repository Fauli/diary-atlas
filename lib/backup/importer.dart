import 'dart:io';

import 'package:archive/archive.dart';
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
}
