import 'dart:io';

import 'package:archive/archive.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../data/db.dart';
import 'integrity.dart';

/// Exports diary data to a backup file.
///
/// Creates a .mab (Memory Atlas Backup) file containing:
/// - db.sqlite (the database)
/// - photos/ (original photos)
/// - thumbs/ (thumbnails)
/// - doodles/ (SVG doodles)
/// - manifest.json (metadata and checksums)
class BackupExporter {
  final AppDatabase _db;

  /// Current app version for manifest.
  static const String appVersion = '1.0.0';

  BackupExporter(this._db);

  /// Exports a complete backup to the specified path.
  ///
  /// Returns the path to the created backup file.
  Future<String> exportBackup({String? outputPath}) async {
    // Generate filename if not provided
    final timestamp = DateTime.now();
    final filename = 'MemoryAtlasBackup_${_formatDate(timestamp)}.mab';

    final outputDir = outputPath != null
        ? Directory(outputPath).parent
        : await getApplicationDocumentsDirectory();

    final backupPath = p.join(outputDir.path, filename);

    // Create archive
    final archive = Archive();

    // Get app data directory
    final appDir = await getApplicationDocumentsDirectory();

    // 1. Export database
    final dbPath = await getDatabasePath();
    final dbFile = File(dbPath);

    // Checkpoint WAL before backup (ensure consistency)
    await _checkpointWal();

    if (await dbFile.exists()) {
      final dbBytes = await dbFile.readAsBytes();
      archive.addFile(ArchiveFile('db.sqlite', dbBytes.length, dbBytes));
    }

    // 2. Export photos
    final photosDir = Directory(p.join(appDir.path, 'photos'));
    if (await photosDir.exists()) {
      await _addDirectoryToArchive(archive, photosDir, 'photos');
    }

    // 3. Export thumbnails
    final thumbsDir = Directory(p.join(appDir.path, 'thumbs'));
    if (await thumbsDir.exists()) {
      await _addDirectoryToArchive(archive, thumbsDir, 'thumbs');
    }

    // 4. Export doodles
    final doodlesDir = Directory(p.join(appDir.path, 'doodles'));
    if (await doodlesDir.exists()) {
      await _addDirectoryToArchive(archive, doodlesDir, 'doodles');
    }

    // 5. Compute checksums and create manifest
    final checksums = <String, String>{};
    for (final file in archive.files) {
      if (file.isFile) {
        final checksum = IntegrityChecker.computeBytesChecksum(file.content);
        checksums[file.name] = checksum;
      }
    }

    // Get counts from database
    final entryCount = await _getEntryCount();
    final photoCount = await _getPhotoCount();

    final manifest = BackupManifest(
      appVersion: appVersion,
      schemaVersion: _db.schemaVersion,
      createdAt: timestamp,
      entryCount: entryCount,
      photoCount: photoCount,
      checksums: checksums,
    );

    final manifestJson = manifest.toJsonString();
    final manifestBytes = manifestJson.codeUnits;
    archive.addFile(ArchiveFile('manifest.json', manifestBytes.length, manifestBytes));

    // 6. Write ZIP file
    final zipData = ZipEncoder().encode(archive);

    final backupFile = File(backupPath);
    await backupFile.writeAsBytes(zipData);

    return backupPath;
  }

  /// Exports backup to the auto-backup directory.
  Future<String> exportAutoBackup() async {
    final appDir = await getApplicationDocumentsDirectory();
    final autoBackupDir = Directory(p.join(appDir.path, 'backups', 'auto'));

    if (!await autoBackupDir.exists()) {
      await autoBackupDir.create(recursive: true);
    }

    final backupPath = await exportBackup(
      outputPath: p.join(autoBackupDir.path, 'temp.mab'),
    );

    // Rename with timestamp
    final timestamp = DateTime.now();
    final filename = 'auto_${_formatDate(timestamp)}.mab';
    final finalPath = p.join(autoBackupDir.path, filename);

    await File(backupPath).rename(finalPath);

    // Clean up old backups (keep last 10)
    await _cleanupOldBackups(autoBackupDir, 10);

    return finalPath;
  }

  /// Checkpoints the WAL file to ensure database consistency.
  Future<void> _checkpointWal() async {
    try {
      await _db.customStatement('PRAGMA wal_checkpoint(TRUNCATE)');
    } catch (e) {
      // Ignore if WAL mode is not enabled
    }
  }

  Future<int> _getEntryCount() async {
    final result = await _db.customSelect('SELECT COUNT(*) as count FROM entries').get();
    return result.first.read<int>('count');
  }

  Future<int> _getPhotoCount() async {
    final result = await _db.customSelect('SELECT COUNT(*) as count FROM photos').get();
    return result.first.read<int>('count');
  }

  Future<void> _addDirectoryToArchive(
    Archive archive,
    Directory dir,
    String archivePath,
  ) async {
    await for (final entity in dir.list(recursive: true)) {
      if (entity is File) {
        final relativePath = p.relative(entity.path, from: dir.path);
        final archiveFilePath = p.join(archivePath, relativePath);
        final bytes = await entity.readAsBytes();
        archive.addFile(ArchiveFile(archiveFilePath, bytes.length, bytes));
      }
    }
  }

  Future<void> _cleanupOldBackups(Directory dir, int keepCount) async {
    final backups = <File>[];

    await for (final entity in dir.list()) {
      if (entity is File && entity.path.endsWith('.mab')) {
        backups.add(entity);
      }
    }

    if (backups.length <= keepCount) return;

    // Sort by modification time (oldest first)
    backups.sort((a, b) {
      final aStat = a.statSync();
      final bStat = b.statSync();
      return aStat.modified.compareTo(bStat.modified);
    });

    // Delete oldest backups
    final toDelete = backups.length - keepCount;
    for (var i = 0; i < toDelete; i++) {
      await backups[i].delete();
    }
  }

  String _formatDate(DateTime date) {
    return '${date.year}-${_pad(date.month)}-${_pad(date.day)}_${_pad(date.hour)}${_pad(date.minute)}';
  }

  String _pad(int n) => n.toString().padLeft(2, '0');
}
