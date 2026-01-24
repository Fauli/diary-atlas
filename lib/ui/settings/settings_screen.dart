import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../ai/ai_settings.dart';
import '../../ai/openai_service.dart';
import '../../backup/backup_service.dart';
import '../../backup/exporter.dart';
import '../../backup/importer.dart';
import '../../backup/integrity.dart' show BackupManifest;
import '../../backup/saf_service.dart';
import '../../main.dart' show backupServiceProvider, databaseProvider;
import '../../notifications/notification_service.dart';
import '../diary/diary_screen.dart' show placementServiceProvider;
import '../export/poster_export_screen.dart';

/// Settings screen with backup, AI, and appearance options.
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  DateTime? _lastBackupTime;
  bool _isExporting = false;
  bool _isRestoring = false;
  bool _isRebuilding = false;
  bool _backupsStale = false;

  // Loading states
  bool _isLoadingBackup = true;
  bool _isLoadingAi = true;
  bool _isLoadingApiKey = true;
  bool _isLoadingLiveBackup = true;

  // AI settings
  final _aiSettings = AiSettingsService();
  final _openAi = OpenAiService();
  AiMode _aiMode = AiMode.off;
  bool _hasApiKey = false;

  // Live backup settings
  LiveBackupConfig? _liveBackupConfig;

  // Reminder settings
  final _notificationService = NotificationService();
  ReminderConfig? _reminderConfig;
  bool _isLoadingReminder = true;

  @override
  void initState() {
    super.initState();
    _loadBackupInfo();
    _loadAiSettings();
    _loadApiKeyStatus();
    _loadLiveBackupConfig();
    _loadReminderConfig();
  }

  Future<void> _loadApiKeyStatus() async {
    final hasKey = await _openAi.hasApiKey();
    if (mounted) {
      setState(() {
        _hasApiKey = hasKey;
        _isLoadingApiKey = false;
      });
    }
  }

  Future<void> _loadBackupInfo() async {
    final service = ref.read(backupServiceProvider);
    final lastBackup = await service.getLastBackupTime();
    final stale = await service.areBackupsStale();
    if (mounted) {
      setState(() {
        _lastBackupTime = lastBackup;
        _backupsStale = stale;
        _isLoadingBackup = false;
      });
    }
  }

  Future<void> _loadAiSettings() async {
    final mode = await _aiSettings.getAiMode();
    if (mounted) {
      setState(() {
        _aiMode = mode;
        _isLoadingAi = false;
      });
    }
  }

  Future<void> _loadLiveBackupConfig() async {
    final service = ref.read(backupServiceProvider);
    final config = await service.getLiveBackupConfig();
    if (mounted) {
      setState(() {
        _liveBackupConfig = config;
        _isLoadingLiveBackup = false;
      });
    }
  }

  Future<void> _loadReminderConfig() async {
    final config = await _notificationService.getReminderConfig();
    if (mounted) {
      setState(() {
        _reminderConfig = config;
        _isLoadingReminder = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
      ),
      body: ListView(
        children: [
          // Backup section
          _SectionHeader(title: 'Backup'),
          // Stale backup warning
          if (_backupsStale && !_isLoadingBackup)
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.errorContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.warning_amber_rounded,
                    color: Theme.of(context).colorScheme.onErrorContainer,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Backup needed',
                          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            color: Theme.of(context).colorScheme.onErrorContainer,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _lastBackupTime == null
                              ? 'You haven\'t created a backup yet'
                              : 'Your last backup was over a week ago',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Theme.of(context).colorScheme.onErrorContainer,
                          ),
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: _isExporting ? null : _exportBackup,
                    child: Text(
                      'Backup now',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onErrorContainer,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ListTile(
            leading: const Icon(Icons.backup_outlined),
            title: const Text('Export Backup'),
            subtitle: _isLoadingBackup
                ? const Text('Loading...')
                : Text(_lastBackupTime != null
                    ? 'Last backup: ${_formatDate(_lastBackupTime!)}'
                    : 'No backups yet'),
            trailing: _isExporting
                ? const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.chevron_right),
            onTap: _isExporting || _isLoadingBackup ? null : _exportBackup,
          ),
          ListTile(
            leading: const Icon(Icons.restore_outlined),
            title: const Text('Restore Backup'),
            subtitle: const Text('Import from a backup file'),
            trailing: _isRestoring
                ? const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.chevron_right),
            onTap: _isRestoring ? null : _restoreBackup,
          ),
          ListTile(
            leading: const Icon(Icons.history_outlined),
            title: const Text('Backup History'),
            subtitle: const Text('View and manage backups'),
            trailing: const Icon(Icons.chevron_right),
            onTap: _showBackupHistory,
          ),
          SwitchListTile(
            secondary: const Icon(Icons.sync_outlined),
            title: const Text('Live Backup'),
            subtitle: _isLoadingLiveBackup
                ? const Text('Loading...')
                : Text(_liveBackupConfig?.enabled == true
                    ? 'Auto-saves: ${_liveBackupConfig?.filename ?? "MemoryAtlas_LiveBackup.mab"}'
                    : 'Automatically backup on every change'),
            value: _liveBackupConfig?.enabled ?? false,
            onChanged: _isLoadingLiveBackup
                ? null
                : (value) async {
                    if (value) {
                      await _configureLiveBackup();
                    } else {
                      await _disableLiveBackup();
                    }
                  },
          ),
          if (_liveBackupConfig?.enabled == true)
            ListTile(
              leading: const SizedBox(width: 24),
              title: const Text('Change Location'),
              subtitle: const Text('Tap to select a different folder'),
              trailing: const Icon(Icons.folder_outlined),
              onTap: _configureLiveBackup,
            ),
          const Divider(),

          // Reminders section
          _SectionHeader(title: 'Reminders'),
          SwitchListTile(
            secondary: const Icon(Icons.notifications_outlined),
            title: const Text('Daily Reminder'),
            subtitle: _isLoadingReminder
                ? const Text('Loading...')
                : Text(_reminderConfig?.enabled == true
                    ? 'Reminder at ${_reminderConfig!.formattedTime}'
                    : 'Get reminded to write in your diary'),
            value: _reminderConfig?.enabled ?? false,
            onChanged: _isLoadingReminder
                ? null
                : (value) async {
                    if (value) {
                      await _enableReminder();
                    } else {
                      await _disableReminder();
                    }
                  },
          ),
          if (_reminderConfig?.enabled == true)
            ListTile(
              leading: const SizedBox(width: 24),
              title: const Text('Reminder Time'),
              subtitle: Text(_reminderConfig!.formattedTime),
              trailing: const Icon(Icons.access_time),
              onTap: _changeReminderTime,
            ),
          const Divider(),

          // AI section
          _SectionHeader(title: 'AI Features'),
          SwitchListTile(
            secondary: const Icon(Icons.auto_awesome_outlined),
            title: const Text('AI Clustering'),
            subtitle: _isLoadingAi
                ? const Text('Loading...')
                : Text(_aiMode == AiMode.off
                    ? 'Use AI to group similar memories'
                    : 'Mode: ${_aiMode.displayName}'),
            value: _aiMode != AiMode.off,
            onChanged: _isLoadingAi
                ? null
                : (value) async {
                    if (value) {
                      // Show mode selection dialog
                      await _showAiModeDialog();
                    } else {
                      // Turn off AI
                      await _aiSettings.setAiMode(AiMode.off);
                      setState(() => _aiMode = AiMode.off);
                    }
                  },
          ),
          if (_aiMode != AiMode.off)
            ListTile(
              leading: const SizedBox(width: 24),
              title: const Text('AI Mode'),
              subtitle: Text(_aiMode.description),
              trailing: const Icon(Icons.chevron_right),
              onTap: _showAiModeDialog,
            ),
          if (_aiMode == AiMode.remote)
            ListTile(
              leading: const SizedBox(width: 24),
              title: const Text('OpenAI API Key'),
              subtitle: _isLoadingApiKey
                  ? const Text('Loading...')
                  : Text(_hasApiKey
                      ? 'API key configured'
                      : 'Required for remote AI'),
              trailing: _isLoadingApiKey
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Icon(
                      _hasApiKey ? Icons.check_circle : Icons.warning_amber,
                      color: _hasApiKey ? Colors.green : Colors.orange,
                    ),
              onTap: _isLoadingApiKey ? null : _showApiKeyDialog,
            ),
          const Divider(),

          // Atlas section
          _SectionHeader(title: 'Atlas'),
          ListTile(
            leading: const Icon(Icons.map_outlined),
            title: const Text('Rebuild Atlas'),
            subtitle: const Text('Re-cluster entries by tags and mood'),
            trailing: _isRebuilding
                ? const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh),
            onTap: _isRebuilding ? null : _rebuildAtlas,
          ),
          ListTile(
            leading: const Icon(Icons.picture_as_pdf_outlined),
            title: const Text('Export Poster'),
            subtitle: const Text('Generate a printable PDF of your atlas'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (context) => const PosterExportScreen(),
                ),
              );
            },
          ),
          const Divider(),

          // Appearance section
          _SectionHeader(title: 'Appearance'),
          ListTile(
            leading: const Icon(Icons.palette_outlined),
            title: const Text('Theme'),
            subtitle: const Text('System default'),
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Theme settings coming soon')),
              );
            },
          ),
          SwitchListTile(
            secondary: const Icon(Icons.animation_outlined),
            title: const Text('Reduce Motion'),
            subtitle: const Text('Disable animations'),
            value: false,
            onChanged: (value) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Motion settings coming soon')),
              );
            },
          ),
          const Divider(),

          // Help section
          _SectionHeader(title: 'Help'),
          ListTile(
            leading: const Icon(Icons.help_outline),
            title: const Text('How to Use'),
            subtitle: const Text('Learn about Memory Atlas'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _showHelpDialog(),
          ),
          const Divider(),

          // About section
          _SectionHeader(title: 'About'),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text('Memory Atlas Diary'),
            subtitle: const Text('Version ${BackupExporter.appVersion}'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (context) => const _AboutScreen(),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Future<void> _exportBackup() async {
    // First, ask user to pick a folder using SAF
    final treeUri = await FilePicker.platform.getDirectoryPath(
      dialogTitle: 'Choose where to save backup',
    );

    if (treeUri == null) return;

    setState(() => _isExporting = true);

    try {
      final db = ref.read(databaseProvider);
      final exporter = BackupExporter(db);

      // Generate filename with timestamp
      final timestamp = DateTime.now();
      final filename = 'MemoryAtlasBackup_${timestamp.year}-${_pad(timestamp.month)}-${_pad(timestamp.day)}_${_pad(timestamp.hour)}${_pad(timestamp.minute)}.mab';

      // Export to temp location first
      final tempPath = await exporter.exportBackup();

      // Copy to SAF location using native code
      await SafService.copyFileToSaf(
        sourcePath: tempPath,
        treeUri: treeUri,
        fileName: filename,
      );

      if (mounted) {
        setState(() {
          _isExporting = false;
          _lastBackupTime = DateTime.now();
          _backupsStale = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Backup saved: $filename'),
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isExporting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Export failed: $e')),
        );
      }
    }
  }

  String _pad(int n) => n.toString().padLeft(2, '0');

  Future<void> _restoreBackup() async {
    // First pick the file
    final result = await FilePicker.platform.pickFiles(
      type: FileType.any,
      allowMultiple: false,
    );

    if (result == null || result.files.isEmpty) return;

    final filePath = result.files.first.path;
    if (filePath == null) return;

    final file = File(filePath);
    await _restoreFromFile(file);
  }

  Future<void> _restoreFromFile(File file) async {
    // Validate backup first
    final validation = await BackupImporter.validateBackup(file);
    if (!validation.isValid) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Invalid backup: ${validation.errors.join(", ")}'),
          ),
        );
      }
      return;
    }

    // Get backup info and merge preview
    final manifest = await BackupImporter.getBackupInfo(file);
    final db = ref.read(databaseProvider);
    final preview = await BackupImporter.previewMerge(file, db);

    if (!mounted) return;

    // Show import options dialog
    final importAction = await showDialog<_ImportAction>(
      context: context,
      builder: (context) => _ImportOptionsDialog(
        manifest: manifest,
        preview: preview,
      ),
    );

    if (importAction == null) return;

    setState(() => _isRestoring = true);

    try {
      if (importAction.mode == _ImportMode.replace) {
        // Full replace restore
        final restoreResult = await BackupImporter.restoreBackup(file);

        if (mounted) {
          setState(() => _isRestoring = false);

          if (restoreResult.success) {
            await showDialog(
              context: context,
              builder: (context) => AlertDialog(
                title: const Text('Restore Complete'),
                content: Text(
                  '${restoreResult.message}\n\n'
                  'Please restart the app to see your restored data.',
                ),
                actions: [
                  FilledButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('OK'),
                  ),
                ],
              ),
            );
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(restoreResult.message)),
            );
          }
        }
      } else {
        // Merge mode
        final mergeResult = await BackupImporter.mergeBackup(
          file,
          db,
          conflictStrategy: importAction.conflictStrategy,
        );

        if (mounted) {
          setState(() => _isRestoring = false);

          if (mergeResult.success) {
            await showDialog(
              context: context,
              builder: (context) => AlertDialog(
                title: const Text('Merge Complete'),
                content: Text(mergeResult.message),
                actions: [
                  FilledButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('OK'),
                  ),
                ],
              ),
            );
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(mergeResult.message)),
            );
          }
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isRestoring = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Import failed: $e')),
        );
      }
    }
  }

  Future<void> _showBackupHistory() async {
    final service = ref.read(backupServiceProvider);
    final autoBackups = await service.listAutoBackups();
    final manualBackups = await service.listManualBackups();

    if (!mounted) return;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        minChildSize: 0.3,
        maxChildSize: 0.9,
        expand: false,
        builder: (context, scrollController) {
          return Column(
            children: [
              const SizedBox(height: 12),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'Backup History',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              Expanded(
                child: ListView(
                  controller: scrollController,
                  children: [
                    if (manualBackups.isNotEmpty) ...[
                      const _SectionHeader(title: 'Manual Backups'),
                      ...manualBackups.map((b) => _BackupTile(
                        backup: b,
                        onRestore: () {
                          Navigator.pop(context);
                          _restoreFromFile(File(b.path));
                        },
                      )),
                    ],
                    if (autoBackups.isNotEmpty) ...[
                      const _SectionHeader(title: 'Automatic Backups'),
                      ...autoBackups.map((b) => _BackupTile(
                        backup: b,
                        onRestore: () {
                          Navigator.pop(context);
                          _restoreFromFile(File(b.path));
                        },
                      )),
                    ],
                    if (manualBackups.isEmpty && autoBackups.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(32),
                        child: Center(
                          child: Text('No backups found'),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);

    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inHours < 1) return '${diff.inMinutes} minutes ago';
    if (diff.inDays < 1) return '${diff.inHours} hours ago';
    if (diff.inDays < 7) return '${diff.inDays} days ago';

    return '${date.day}/${date.month}/${date.year}';
  }

  Future<void> _showAiModeDialog() async {
    final selectedMode = await showDialog<AiMode>(
      context: context,
      builder: (context) => _AiModeDialog(
        currentMode: _aiMode,
        aiSettings: _aiSettings,
      ),
    );

    if (selectedMode != null && mounted) {
      final success = await _aiSettings.setAiMode(selectedMode);
      if (success) {
        setState(() => _aiMode = selectedMode);
      }
    }
  }

  Future<void> _rebuildAtlas() async {
    // Confirm with user
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Rebuild Atlas'),
        content: const Text(
          'This will re-cluster all your entries based on their tags and mood. '
          'Entries with similar tags will be grouped into islands together.\n\n'
          'This may take a moment if you have many entries.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Rebuild'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() => _isRebuilding = true);

    try {
      final placementService = ref.read(placementServiceProvider);
      await placementService.rebuildAll();

      if (mounted) {
        setState(() => _isRebuilding = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Atlas rebuilt successfully'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isRebuilding = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Rebuild failed: $e')),
        );
      }
    }
  }

  Future<void> _showApiKeyDialog() async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => _ApiKeyDialog(openAi: _openAi),
    );

    if (result == true && mounted) {
      await _loadApiKeyStatus();
    }
  }

  Future<void> _configureLiveBackup() async {
    // Use FilePicker to get directory path
    final selectedPath = await FilePicker.platform.getDirectoryPath(
      dialogTitle: 'Choose Backup Folder',
    );

    if (selectedPath == null) return;

    final service = ref.read(backupServiceProvider);
    final error = await service.enableLiveBackup(selectedPath);

    if (mounted) {
      await _loadLiveBackupConfig();
      if (context.mounted) {
        if (error != null) {
          // Show error
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Live backup failed: $error'),
              backgroundColor: Theme.of(context).colorScheme.error,
              duration: const Duration(seconds: 5),
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Live backup enabled! File will be updated on every change.'),
              duration: Duration(seconds: 4),
            ),
          );
        }
      }
    }
  }

  Future<void> _disableLiveBackup() async {
    final service = ref.read(backupServiceProvider);
    await service.disableLiveBackup();

    if (mounted) {
      await _loadLiveBackupConfig();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Live backup disabled')),
        );
      }
    }
  }

  Future<void> _enableReminder() async {
    // Request notification permissions
    final granted = await _notificationService.requestPermissions();
    if (!granted) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please enable notifications in system settings'),
          ),
        );
      }
      return;
    }

    // Show time picker
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: _reminderConfig?.hour ?? 19,
        minute: _reminderConfig?.minute ?? 0,
      ),
      helpText: 'When should we remind you?',
    );

    if (time != null && mounted) {
      try {
        await _notificationService.scheduleDailyReminder(time.hour, time.minute);
      } catch (e) {
        debugPrint('Error scheduling reminder: $e');
      }

      // Always reload config - the enabled state is saved first in scheduleDailyReminder
      await _loadReminderConfig();

      if (context.mounted && _reminderConfig?.enabled == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Daily reminder set for ${_reminderConfig!.formattedTime}'),
          ),
        );
      }
    }
  }

  Future<void> _disableReminder() async {
    await _notificationService.cancelDailyReminder();
    await _loadReminderConfig();

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Daily reminder disabled')),
      );
    }
  }

  Future<void> _changeReminderTime() async {
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: _reminderConfig?.hour ?? 19,
        minute: _reminderConfig?.minute ?? 0,
      ),
      helpText: 'When should we remind you?',
    );

    if (time != null && mounted) {
      await _notificationService.scheduleDailyReminder(time.hour, time.minute);
      await _loadReminderConfig();

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Reminder changed to ${_reminderConfig!.formattedTime}'),
          ),
        );
      }
    }
  }

  void _showHelpDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.help_outline),
            SizedBox(width: 12),
            Text('How to Use'),
          ],
        ),
        content: const SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _HelpSection(
                icon: Icons.edit_note,
                title: 'Creating Entries',
                content: 'Tap the + button to create a new memory. Add a title, '
                    'describe what happened, and select your mood on the 2D picker. '
                    'You can also add photos and tags.',
              ),
              SizedBox(height: 16),
              _HelpSection(
                icon: Icons.mood,
                title: 'Mood Picker',
                content: 'The mood picker uses two dimensions:\n'
                    '• Left/Right: How pleasant you feel (sad ↔ happy)\n'
                    '• Up/Down: Your energy level (calm ↔ excited)',
              ),
              SizedBox(height: 16),
              _HelpSection(
                icon: Icons.lock,
                title: 'Personal Memories',
                content: 'Mark an entry as "Personal" to hide it from the home screen '
                    'widget and other public surfaces. Personal entries are still '
                    'included in backups.',
              ),
              SizedBox(height: 16),
              _HelpSection(
                icon: Icons.map,
                title: 'The Atlas',
                content: 'Your memories are displayed on an interactive map. Similar '
                    'memories cluster together based on mood and tags. Pan and zoom '
                    'to explore your memory landscape.',
              ),
              SizedBox(height: 16),
              _HelpSection(
                icon: Icons.auto_awesome,
                title: 'Year Constellation',
                content: 'View your year as a spiral of stars. Each star is a memory, '
                    'colored by mood. Connected lines show your journey through time.',
              ),
              SizedBox(height: 16),
              _HelpSection(
                icon: Icons.backup,
                title: 'Backups',
                content: 'Your memories are precious! Enable Live Backup to automatically '
                    'save to a folder of your choice. You can also manually export '
                    'and restore backups at any time.',
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Got it'),
          ),
        ],
      ),
    );
  }
}

/// Help section item for the help dialog.
class _HelpSection extends StatelessWidget {
  final IconData icon;
  final String title;
  final String content;

  const _HelpSection({
    required this.icon,
    required this.title,
    required this.content,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 18, color: theme.colorScheme.primary),
            const SizedBox(width: 8),
            Text(
              title,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          content,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

/// Dialog for entering and validating OpenAI API key.
class _ApiKeyDialog extends StatefulWidget {
  final OpenAiService openAi;

  const _ApiKeyDialog({required this.openAi});

  @override
  State<_ApiKeyDialog> createState() => _ApiKeyDialogState();
}

class _ApiKeyDialogState extends State<_ApiKeyDialog> {
  final _controller = TextEditingController();
  bool _isValidating = false;
  bool _obscureText = true;
  String? _errorMessage;
  bool _hasExistingKey = false;

  @override
  void initState() {
    super.initState();
    _loadExistingKey();
  }

  Future<void> _loadExistingKey() async {
    final key = await widget.openAi.getApiKey();
    if (key != null && key.isNotEmpty && mounted) {
      setState(() {
        _hasExistingKey = true;
        // Show masked version
        _controller.text = '${'*' * 20}${key.substring(key.length - 4)}';
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AlertDialog(
      title: const Text('OpenAI API Key'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Enter your OpenAI API key to enable remote AI features. '
            'Your key is stored securely on your device.',
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            obscureText: _obscureText,
            decoration: InputDecoration(
              labelText: 'API Key',
              hintText: 'sk-...',
              border: const OutlineInputBorder(),
              errorText: _errorMessage,
              suffixIcon: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: Icon(
                      _obscureText ? Icons.visibility : Icons.visibility_off,
                    ),
                    onPressed: () {
                      setState(() => _obscureText = !_obscureText);
                    },
                  ),
                  if (_hasExistingKey)
                    IconButton(
                      icon: const Icon(Icons.delete_outline),
                      onPressed: _removeKey,
                      tooltip: 'Remove API key',
                    ),
                ],
              ),
            ),
            onChanged: (_) {
              if (_errorMessage != null) {
                setState(() => _errorMessage = null);
              }
            },
          ),
          const SizedBox(height: 12),
          InkWell(
            onTap: () {
              // Could open browser to OpenAI API keys page
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Get your API key at platform.openai.com'),
                ),
              );
            },
            child: Text(
              'Get an API key from OpenAI',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.primary,
                decoration: TextDecoration.underline,
              ),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _isValidating ? null : _validateAndSave,
          child: _isValidating
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Save'),
        ),
      ],
    );
  }

  Future<void> _validateAndSave() async {
    final key = _controller.text.trim();

    // If showing masked key and unchanged, just close
    if (_hasExistingKey && key.startsWith('*')) {
      Navigator.pop(context, false);
      return;
    }

    if (key.isEmpty) {
      setState(() => _errorMessage = 'Please enter an API key');
      return;
    }

    if (!key.startsWith('sk-')) {
      setState(() => _errorMessage = 'API key should start with "sk-"');
      return;
    }

    setState(() {
      _isValidating = true;
      _errorMessage = null;
    });

    final result = await widget.openAi.validateApiKey(key);

    if (!mounted) return;

    if (result.isValid) {
      await widget.openAi.setApiKey(key);
      if (mounted) {
        Navigator.pop(context, true);
      }
    } else {
      setState(() {
        _isValidating = false;
        _errorMessage = result.message;
      });
    }
  }

  Future<void> _removeKey() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove API Key'),
        content: const Text(
          'Are you sure you want to remove your API key? '
          'Remote AI features will stop working.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            child: const Text('Remove'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await widget.openAi.clearApiKey();
      if (mounted) {
        Navigator.pop(context, true);
      }
    }
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;

  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: Theme.of(context).colorScheme.primary,
            ),
      ),
    );
  }
}

class _BackupTile extends StatelessWidget {
  final BackupInfo backup;
  final VoidCallback? onRestore;

  const _BackupTile({required this.backup, this.onRestore});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: const Icon(Icons.archive_outlined),
      title: Text(backup.filename),
      subtitle: Text('${backup.formattedDate} - ${backup.formattedSize}'),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            icon: const Icon(Icons.restore_outlined),
            tooltip: 'Restore from this backup',
            onPressed: onRestore,
          ),
          IconButton(
            icon: const Icon(Icons.share_outlined),
            tooltip: 'Share',
            onPressed: () async {
              await Share.shareXFiles([XFile(backup.path)]);
            },
          ),
        ],
      ),
    );
  }
}

/// Dialog for selecting AI processing mode.
class _AiModeDialog extends StatefulWidget {
  final AiMode currentMode;
  final AiSettingsService aiSettings;

  const _AiModeDialog({
    required this.currentMode,
    required this.aiSettings,
  });

  @override
  State<_AiModeDialog> createState() => _AiModeDialogState();
}

class _AiModeDialogState extends State<_AiModeDialog> {
  late AiMode _selectedMode;
  bool _hasRemoteConsent = false;

  @override
  void initState() {
    super.initState();
    _selectedMode = widget.currentMode == AiMode.off
        ? AiMode.onDevice
        : widget.currentMode;
    _checkRemoteConsent();
  }

  Future<void> _checkRemoteConsent() async {
    final consent = await widget.aiSettings.hasRemoteConsent();
    if (mounted) {
      setState(() => _hasRemoteConsent = consent);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AlertDialog(
      title: const Text('AI Mode'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Choose how AI processes your diary entries to find similar memories.',
          ),
          const SizedBox(height: 16),
          _buildModeOption(AiMode.onDevice, theme),
          const SizedBox(height: 8),
          _buildModeOption(AiMode.remote, theme),
          if (_selectedMode == AiMode.remote && !_hasRemoteConsent) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: theme.colorScheme.errorContainer,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.warning_amber_outlined,
                    color: theme.colorScheme.onErrorContainer,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Remote mode sends your diary text to AI servers. '
                      'Your data is processed securely but leaves your device.',
                      style: TextStyle(
                        color: theme.colorScheme.onErrorContainer,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _handleApply,
          child: const Text('Apply'),
        ),
      ],
    );
  }

  Future<void> _handleApply() async {
    if (_selectedMode == AiMode.remote && !_hasRemoteConsent) {
      // Show consent dialog
      final consented = await _showRemoteConsentDialog();
      if (!consented) return;
    }
    if (mounted) {
      Navigator.pop(context, _selectedMode);
    }
  }

  Widget _buildModeOption(AiMode mode, ThemeData theme) {
    final isSelected = _selectedMode == mode;

    return InkWell(
      onTap: () => setState(() => _selectedMode = mode),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          border: Border.all(
            color: isSelected
                ? theme.colorScheme.primary
                : theme.colorScheme.outline,
            width: isSelected ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(
              isSelected
                  ? Icons.radio_button_checked
                  : Icons.radio_button_unchecked,
              color: isSelected
                  ? theme.colorScheme.primary
                  : theme.colorScheme.outline,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        mode.displayName,
                        style: theme.textTheme.titleSmall,
                      ),
                      if (mode == AiMode.onDevice) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primaryContainer,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            'Recommended',
                            style: TextStyle(
                              fontSize: 10,
                              color: theme.colorScheme.onPrimaryContainer,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    mode.description,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<bool> _showRemoteConsentDialog() async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remote AI Consent'),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'By enabling remote AI, you agree that:',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 12),
            Text('• Your diary text will be sent to AI servers for processing'),
            SizedBox(height: 4),
            Text('• Data is encrypted in transit and not stored permanently'),
            SizedBox(height: 4),
            Text('• You can revoke consent at any time in settings'),
            SizedBox(height: 16),
            Text(
              'Your photos and personal files are never uploaded.',
              style: TextStyle(fontStyle: FontStyle.italic),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              widget.aiSettings.recordRemoteConsent();
              Navigator.pop(context, true);
            },
            child: const Text('I Agree'),
          ),
        ],
      ),
    );

    if (result == true) {
      setState(() => _hasRemoteConsent = true);
      return true;
    }
    return false;
  }
}

/// Import mode selection.
enum _ImportMode { replace, merge }

/// Result of import options dialog.
class _ImportAction {
  final _ImportMode mode;
  final MergeConflictStrategy conflictStrategy;

  const _ImportAction({
    required this.mode,
    this.conflictStrategy = MergeConflictStrategy.skipExisting,
  });
}

/// Dialog for choosing import options (replace vs merge).
class _ImportOptionsDialog extends StatefulWidget {
  final BackupManifest? manifest;
  final MergePreview? preview;

  const _ImportOptionsDialog({
    required this.manifest,
    required this.preview,
  });

  @override
  State<_ImportOptionsDialog> createState() => _ImportOptionsDialogState();
}

class _ImportOptionsDialogState extends State<_ImportOptionsDialog> {
  _ImportMode _mode = _ImportMode.merge;
  MergeConflictStrategy _conflictStrategy = MergeConflictStrategy.skipExisting;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final preview = widget.preview;
    final manifest = widget.manifest;

    return AlertDialog(
      title: const Text('Import Backup'),
      content: SizedBox(
        width: double.maxFinite,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Backup info
              if (manifest != null) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.archive_outlined,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${manifest.entryCount} entries, ${manifest.photoCount} photos',
                              style: theme.textTheme.titleSmall,
                            ),
                            Text(
                              'Created ${_formatBackupDate(manifest.createdAt)}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // Merge preview
              if (preview != null && _mode == _ImportMode.merge) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primaryContainer.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Merge Preview',
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: theme.colorScheme.primary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      _buildPreviewRow(
                        Icons.add_circle_outline,
                        '${preview.newEntries} new entries',
                        Colors.green,
                      ),
                      if (preview.conflictingEntries > 0)
                        _buildPreviewRow(
                          Icons.warning_amber_outlined,
                          '${preview.conflictingEntries} already exist',
                          Colors.orange,
                        ),
                      if (preview.newPhotos > 0)
                        _buildPreviewRow(
                          Icons.photo_outlined,
                          '${preview.newPhotos} new photos',
                          Colors.blue,
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // Import mode selection
              Text(
                'Import Mode',
                style: theme.textTheme.titleSmall,
              ),
              const SizedBox(height: 8),

              // Merge option
              _buildModeOption(
                mode: _ImportMode.merge,
                title: 'Merge',
                subtitle: 'Add new entries, keep existing data',
                icon: Icons.merge_type,
                recommended: true,
              ),
              const SizedBox(height: 8),

              // Replace option
              _buildModeOption(
                mode: _ImportMode.replace,
                title: 'Replace All',
                subtitle: 'Delete current diary and restore from backup',
                icon: Icons.swap_horiz,
                isDestructive: true,
              ),

              // Conflict handling (only shown for merge mode with conflicts)
              if (_mode == _ImportMode.merge &&
                  preview != null &&
                  preview.conflictingEntries > 0) ...[
                const SizedBox(height: 16),
                Text(
                  'When entries already exist:',
                  style: theme.textTheme.titleSmall,
                ),
                const SizedBox(height: 8),
                _buildConflictOption(
                  strategy: MergeConflictStrategy.skipExisting,
                  title: 'Keep current',
                  subtitle: 'Skip entries that already exist',
                ),
                _buildConflictOption(
                  strategy: MergeConflictStrategy.overwriteExisting,
                  title: 'Use backup version',
                  subtitle: 'Replace with backup entries',
                ),
                _buildConflictOption(
                  strategy: MergeConflictStrategy.keepBoth,
                  title: 'Keep both',
                  subtitle: 'Import as separate entries',
                ),
              ],

              // Warning for replace mode
              if (_mode == _ImportMode.replace) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.errorContainer,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.warning_amber,
                        color: theme.colorScheme.onErrorContainer,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'This will permanently delete all current diary '
                          'entries and replace them with the backup.',
                          style: TextStyle(
                            color: theme.colorScheme.onErrorContainer,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(
            context,
            _ImportAction(
              mode: _mode,
              conflictStrategy: _conflictStrategy,
            ),
          ),
          style: _mode == _ImportMode.replace
              ? FilledButton.styleFrom(
                  backgroundColor: theme.colorScheme.error,
                )
              : null,
          child: Text(_mode == _ImportMode.replace ? 'Replace' : 'Merge'),
        ),
      ],
    );
  }

  Widget _buildPreviewRow(IconData icon, String text, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 8),
          Text(text),
        ],
      ),
    );
  }

  Widget _buildModeOption({
    required _ImportMode mode,
    required String title,
    required String subtitle,
    required IconData icon,
    bool recommended = false,
    bool isDestructive = false,
  }) {
    final theme = Theme.of(context);
    final isSelected = _mode == mode;

    return InkWell(
      onTap: () => setState(() => _mode = mode),
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          border: Border.all(
            color: isSelected
                ? (isDestructive
                    ? theme.colorScheme.error
                    : theme.colorScheme.primary)
                : theme.colorScheme.outline.withValues(alpha: 0.5),
            width: isSelected ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            Icon(
              isSelected
                  ? Icons.radio_button_checked
                  : Icons.radio_button_unchecked,
              color: isSelected
                  ? (isDestructive
                      ? theme.colorScheme.error
                      : theme.colorScheme.primary)
                  : theme.colorScheme.outline,
            ),
            const SizedBox(width: 12),
            Icon(
              icon,
              color: isDestructive ? theme.colorScheme.error : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        title,
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: isDestructive ? theme.colorScheme.error : null,
                        ),
                      ),
                      if (recommended) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primaryContainer,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            'Recommended',
                            style: TextStyle(
                              fontSize: 10,
                              color: theme.colorScheme.onPrimaryContainer,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  Text(
                    subtitle,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildConflictOption({
    required MergeConflictStrategy strategy,
    required String title,
    required String subtitle,
  }) {
    final theme = Theme.of(context);
    final isSelected = _conflictStrategy == strategy;

    return InkWell(
      onTap: () => setState(() => _conflictStrategy = strategy),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Icon(
              isSelected
                  ? Icons.radio_button_checked
                  : Icons.radio_button_unchecked,
              size: 20,
              color: isSelected
                  ? theme.colorScheme.primary
                  : theme.colorScheme.outline,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: theme.textTheme.bodyMedium),
                  Text(
                    subtitle,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatBackupDate(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);

    if (diff.inDays == 0) return 'today';
    if (diff.inDays == 1) return 'yesterday';
    if (diff.inDays < 7) return '${diff.inDays} days ago';

    return '${date.day}/${date.month}/${date.year}';
  }
}

/// About screen with app information and credits.
class _AboutScreen extends StatelessWidget {
  const _AboutScreen();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Background image
          Image.asset(
            'assets/otter-dream-ship.png',
            fit: BoxFit.cover,
          ),

          // Gradient overlay for readability
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withValues(alpha: 0.4),
                  Colors.black.withValues(alpha: 0.2),
                  Colors.black.withValues(alpha: 0.6),
                ],
                stops: const [0.0, 0.5, 1.0],
              ),
            ),
          ),

          // Content
          SafeArea(
            child: Column(
              children: [
                // App bar
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back, color: Colors.white),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
                ),

                // Top content - "Created with love by Fauli"
                const SizedBox(height: 40),
                Text(
                  'Created with love by',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: Colors.white.withValues(alpha: 0.9),
                    fontWeight: FontWeight.w300,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Fauli',
                  style: theme.textTheme.headlineLarge?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 2,
                  ),
                ),

                const Spacer(),

                // Bottom content - App info
                Container(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      // App icon
                      Container(
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.3),
                              blurRadius: 20,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(20),
                          child: Image.asset(
                            'assets/icon.png',
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Memory Atlas',
                        style: theme.textTheme.headlineSmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Version ${BackupExporter.appVersion}',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: Colors.white.withValues(alpha: 0.7),
                        ),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        'A private, beautiful diary where\nyour memories become an explorable atlas.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: Colors.white.withValues(alpha: 0.8),
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 32),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
