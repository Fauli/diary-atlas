import 'dart:async';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/db.dart';
import 'exporter.dart';

/// Service for managing automatic backups.
///
/// Features:
/// - Automatic backups once per 24 hours
/// - Triggered after N structural changes (debounced)
/// - Keeps last 10 rolling backups
class BackupService {
  final AppDatabase _db;

  /// Key for storing last backup timestamp in SharedPreferences.
  static const String _lastBackupKey = 'last_auto_backup_timestamp';

  /// Key for storing change count since last backup.
  static const String _changeCountKey = 'changes_since_backup';

  /// Minimum interval between automatic backups (24 hours).
  static const Duration minBackupInterval = Duration(hours: 24);

  /// Number of changes that trigger a backup.
  static const int changeThreshold = 10;

  /// Debounce duration for change-triggered backups.
  static const Duration debounceDuration = Duration(minutes: 5);

  Timer? _debounceTimer;

  BackupService(this._db);

  /// Checks if an automatic backup is needed and performs it if so.
  Future<String?> checkAndBackup() async {
    final prefs = await SharedPreferences.getInstance();
    final lastBackupMs = prefs.getInt(_lastBackupKey) ?? 0;
    final lastBackup = DateTime.fromMillisecondsSinceEpoch(lastBackupMs);
    final now = DateTime.now();

    // Check if 24 hours have passed
    if (now.difference(lastBackup) >= minBackupInterval) {
      return await performAutoBackup();
    }

    return null;
  }

  /// Records a change to the diary (entry created/updated/deleted).
  ///
  /// May trigger a debounced backup if change threshold is reached.
  Future<void> recordChange() async {
    final prefs = await SharedPreferences.getInstance();
    final changeCount = (prefs.getInt(_changeCountKey) ?? 0) + 1;
    await prefs.setInt(_changeCountKey, changeCount);

    if (changeCount >= changeThreshold) {
      // Debounce the backup
      _debounceTimer?.cancel();
      _debounceTimer = Timer(debounceDuration, () async {
        await performAutoBackup();
      });
    }
  }

  /// Performs an automatic backup.
  Future<String?> performAutoBackup() async {
    try {
      final exporter = BackupExporter(_db);
      final path = await exporter.exportAutoBackup();

      // Update last backup timestamp
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_lastBackupKey, DateTime.now().millisecondsSinceEpoch);
      await prefs.setInt(_changeCountKey, 0);

      return path;
    } catch (e) {
      // Log error but don't crash the app
      return null;
    }
  }

  /// Gets the timestamp of the last successful backup.
  Future<DateTime?> getLastBackupTime() async {
    final prefs = await SharedPreferences.getInstance();
    final lastBackupMs = prefs.getInt(_lastBackupKey);
    if (lastBackupMs == null || lastBackupMs == 0) return null;
    return DateTime.fromMillisecondsSinceEpoch(lastBackupMs);
  }

  /// Lists all available auto-backups.
  Future<List<BackupInfo>> listAutoBackups() async {
    final appDir = await getApplicationDocumentsDirectory();
    final backupDir = Directory(p.join(appDir.path, 'backups', 'auto'));

    if (!await backupDir.exists()) {
      return [];
    }

    final backups = <BackupInfo>[];
    await for (final entity in backupDir.list()) {
      if (entity is File && entity.path.endsWith('.mab')) {
        final stat = await entity.stat();
        backups.add(BackupInfo(
          path: entity.path,
          filename: p.basename(entity.path),
          createdAt: stat.modified,
          sizeBytes: stat.size,
        ));
      }
    }

    // Sort by date, newest first
    backups.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return backups;
  }

  /// Lists all manual backups in the documents directory.
  Future<List<BackupInfo>> listManualBackups() async {
    final appDir = await getApplicationDocumentsDirectory();
    final backupDir = Directory(p.join(appDir.path, 'backups', 'manual'));

    if (!await backupDir.exists()) {
      return [];
    }

    final backups = <BackupInfo>[];
    await for (final entity in backupDir.list()) {
      if (entity is File && entity.path.endsWith('.mab')) {
        final stat = await entity.stat();
        backups.add(BackupInfo(
          path: entity.path,
          filename: p.basename(entity.path),
          createdAt: stat.modified,
          sizeBytes: stat.size,
        ));
      }
    }

    backups.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return backups;
  }

  /// Creates a manual backup that can be shared/exported.
  Future<String> createManualBackup() async {
    final appDir = await getApplicationDocumentsDirectory();
    final backupDir = Directory(p.join(appDir.path, 'backups', 'manual'));

    if (!await backupDir.exists()) {
      await backupDir.create(recursive: true);
    }

    final exporter = BackupExporter(_db);
    final timestamp = DateTime.now();
    final filename = 'MemoryAtlasBackup_${_formatDate(timestamp)}.mab';
    final outputPath = p.join(backupDir.path, filename);

    // Export to a temp location first
    final tempPath = await exporter.exportBackup();

    // Move to manual backup directory
    await File(tempPath).rename(outputPath);

    return outputPath;
  }

  /// Checks if backups are stale (no backup in last 7 days).
  Future<bool> areBackupsStale() async {
    final lastBackup = await getLastBackupTime();
    if (lastBackup == null) return true;

    final now = DateTime.now();
    return now.difference(lastBackup) > const Duration(days: 7);
  }

  String _formatDate(DateTime date) {
    return '${date.year}-${_pad(date.month)}-${_pad(date.day)}_${_pad(date.hour)}${_pad(date.minute)}';
  }

  String _pad(int n) => n.toString().padLeft(2, '0');

  void dispose() {
    _debounceTimer?.cancel();
  }
}

/// Information about a backup file.
class BackupInfo {
  final String path;
  final String filename;
  final DateTime createdAt;
  final int sizeBytes;

  const BackupInfo({
    required this.path,
    required this.filename,
    required this.createdAt,
    required this.sizeBytes,
  });

  /// Formatted file size.
  String get formattedSize {
    if (sizeBytes < 1024) return '$sizeBytes B';
    if (sizeBytes < 1024 * 1024) return '${(sizeBytes / 1024).toStringAsFixed(1)} KB';
    return '${(sizeBytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  /// Formatted creation date.
  String get formattedDate {
    return '${createdAt.year}-${_pad(createdAt.month)}-${_pad(createdAt.day)} '
        '${_pad(createdAt.hour)}:${_pad(createdAt.minute)}';
  }

  String _pad(int n) => n.toString().padLeft(2, '0');
}
