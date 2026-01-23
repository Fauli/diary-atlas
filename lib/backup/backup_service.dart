import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/db.dart';
import 'exporter.dart';
import 'saf_service.dart';

/// Service for managing automatic backups.
///
/// Features:
/// - Automatic backups once per 24 hours
/// - Triggered after N structural changes (debounced)
/// - Keeps last 10 rolling backups
/// - **Live backup**: Single file that updates on every change
class BackupService {
  final AppDatabase _db;

  /// Key for storing last backup timestamp in SharedPreferences.
  static const String _lastBackupKey = 'last_auto_backup_timestamp';

  /// Key for storing change count since last backup.
  static const String _changeCountKey = 'changes_since_backup';

  /// Key for storing live backup directory path/URI in SharedPreferences.
  static const String _liveBackupDirKey = 'live_backup_dir';

  /// Key for storing live backup filename in SharedPreferences.
  static const String _liveBackupFilenameKey = 'live_backup_filename';

  /// Key for storing live backup enabled state.
  static const String _liveBackupEnabledKey = 'live_backup_enabled';

  /// Minimum interval between automatic backups (24 hours).
  static const Duration minBackupInterval = Duration(hours: 24);

  /// Number of changes that trigger a backup.
  static const int changeThreshold = 10;

  /// Debounce duration for change-triggered backups.
  static const Duration debounceDuration = Duration(minutes: 5);

  /// Debounce duration for live backups (shorter, for quick saves).
  static const Duration liveBackupDebounce = Duration(seconds: 3);

  Timer? _debounceTimer;
  Timer? _liveBackupTimer;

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
  /// Also triggers a live backup if enabled.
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

    // Trigger live backup if enabled
    await _triggerLiveBackup();
  }

  /// Triggers a debounced live backup.
  Future<void> _triggerLiveBackup() async {
    final prefs = await SharedPreferences.getInstance();
    final enabled = prefs.getBool(_liveBackupEnabledKey) ?? false;
    if (!enabled) return;

    // Debounce live backups
    _liveBackupTimer?.cancel();
    _liveBackupTimer = Timer(liveBackupDebounce, () async {
      await performLiveBackup();
    });
  }

  /// Performs a live backup to the configured location.
  /// Returns error message if failed, null if successful.
  Future<String?> performLiveBackup() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final backupDir = prefs.getString(_liveBackupDirKey);
      final filename = prefs.getString(_liveBackupFilenameKey) ?? 'MemoryAtlas_LiveBackup.mab';

      if (backupDir == null || backupDir.isEmpty) {
        return 'Live backup folder not configured';
      }

      final exporter = BackupExporter(_db);

      // Export to temp location first
      final tempPath = await exporter.exportBackup();

      // Copy to selected folder using native code (handles both paths and content URIs)
      final success = await SafService.copyFileToSaf(
        sourcePath: tempPath,
        treeUri: backupDir,
        fileName: filename,
      );

      if (!success) {
        // Clean up temp file
        try {
          await File(tempPath).delete();
        } catch (_) {}
        return 'Failed to write backup to selected folder';
      }

      debugPrint('Live backup updated: $filename to $backupDir');
      return null; // Success
    } catch (e) {
      debugPrint('Live backup failed: $e');
      return 'Live backup failed: $e';
    }
  }

  /// Enables live backup to the specified directory.
  /// Returns error message if initial backup failed, null if successful.
  Future<String?> enableLiveBackup(String backupDir, {String filename = 'MemoryAtlas_LiveBackup.mab'}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_liveBackupDirKey, backupDir);
    await prefs.setString(_liveBackupFilenameKey, filename);
    await prefs.setBool(_liveBackupEnabledKey, true);

    // Perform initial backup immediately and return result
    return await performLiveBackup();
  }

  /// Disables live backup.
  Future<void> disableLiveBackup() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_liveBackupEnabledKey, false);
  }

  /// Gets the current live backup configuration.
  Future<LiveBackupConfig> getLiveBackupConfig() async {
    final prefs = await SharedPreferences.getInstance();
    return LiveBackupConfig(
      enabled: prefs.getBool(_liveBackupEnabledKey) ?? false,
      backupDir: prefs.getString(_liveBackupDirKey),
      filename: prefs.getString(_liveBackupFilenameKey) ?? 'MemoryAtlas_LiveBackup.mab',
    );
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
    _liveBackupTimer?.cancel();
  }
}

/// Configuration for live backup feature.
class LiveBackupConfig {
  final bool enabled;
  final String? backupDir;
  final String filename;

  const LiveBackupConfig({
    required this.enabled,
    this.backupDir,
    this.filename = 'MemoryAtlas_LiveBackup.mab',
  });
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
