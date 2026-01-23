import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../ai/ai_settings.dart';
import '../../ai/openai_service.dart';
import '../../backup/backup_service.dart';
import '../../backup/exporter.dart';
import '../../backup/importer.dart';
import '../../main.dart' show backupServiceProvider;
import '../diary/diary_screen.dart' show placementServiceProvider;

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

  // AI settings
  final _aiSettings = AiSettingsService();
  final _openAi = OpenAiService();
  AiMode _aiMode = AiMode.off;
  bool _hasApiKey = false;

  @override
  void initState() {
    super.initState();
    _loadBackupInfo();
    _loadAiSettings();
    _loadApiKeyStatus();
  }

  Future<void> _loadApiKeyStatus() async {
    final hasKey = await _openAi.hasApiKey();
    if (mounted) {
      setState(() => _hasApiKey = hasKey);
    }
  }

  Future<void> _loadBackupInfo() async {
    final service = ref.read(backupServiceProvider);
    final lastBackup = await service.getLastBackupTime();
    if (mounted) {
      setState(() {
        _lastBackupTime = lastBackup;
      });
    }
  }

  Future<void> _loadAiSettings() async {
    final mode = await _aiSettings.getAiMode();
    if (mounted) {
      setState(() {
        _aiMode = mode;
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
          ListTile(
            leading: const Icon(Icons.backup_outlined),
            title: const Text('Export Backup'),
            subtitle: Text(_lastBackupTime != null
                ? 'Last backup: ${_formatDate(_lastBackupTime!)}'
                : 'No backups yet'),
            trailing: _isExporting
                ? const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.chevron_right),
            onTap: _isExporting ? null : _exportBackup,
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
          const Divider(),

          // AI section
          _SectionHeader(title: 'AI Features'),
          SwitchListTile(
            secondary: const Icon(Icons.auto_awesome_outlined),
            title: const Text('AI Clustering'),
            subtitle: Text(_aiMode == AiMode.off
                ? 'Use AI to group similar memories'
                : 'Mode: ${_aiMode.displayName}'),
            value: _aiMode != AiMode.off,
            onChanged: (value) async {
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
              subtitle: Text(_hasApiKey
                  ? 'API key configured'
                  : 'Required for remote AI'),
              trailing: Icon(
                _hasApiKey ? Icons.check_circle : Icons.warning_amber,
                color: _hasApiKey ? Colors.green : Colors.orange,
              ),
              onTap: _showApiKeyDialog,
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

          // About section
          _SectionHeader(title: 'About'),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text('Memory Atlas Diary'),
            subtitle: const Text('Version ${BackupExporter.appVersion}'),
          ),
        ],
      ),
    );
  }

  Future<void> _exportBackup() async {
    setState(() => _isExporting = true);

    try {
      final service = ref.read(backupServiceProvider);
      final path = await service.createManualBackup();

      if (mounted) {
        setState(() => _isExporting = false);
        _lastBackupTime = DateTime.now();

        // Show options to share or just confirm
        final action = await showDialog<String>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Backup Created'),
            content: const Text(
              'Your backup has been created. Would you like to share it?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, 'close'),
                child: const Text('Done'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, 'share'),
                child: const Text('Share'),
              ),
            ],
          ),
        );

        if (action == 'share') {
          await Share.shareXFiles([XFile(path)], subject: 'Memory Atlas Backup');
        }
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

  Future<void> _restoreBackup() async {
    // Warn user first
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Restore Backup'),
        content: const Text(
          'This will replace all your current diary data with the backup. '
          'This action cannot be undone.\n\n'
          'Are you sure you want to continue?',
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
            child: const Text('Restore'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    // Pick file
    final result = await FilePicker.platform.pickFiles(
      type: FileType.any,
      allowMultiple: false,
    );

    if (result == null || result.files.isEmpty) return;

    final filePath = result.files.first.path;
    if (filePath == null) return;

    setState(() => _isRestoring = true);

    try {
      final file = File(filePath);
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
    } catch (e) {
      if (mounted) {
        setState(() => _isRestoring = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Restore failed: $e')),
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
                      ...manualBackups.map((b) => _BackupTile(backup: b)),
                    ],
                    if (autoBackups.isNotEmpty) ...[
                      const _SectionHeader(title: 'Automatic Backups'),
                      ...autoBackups.map((b) => _BackupTile(backup: b)),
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

  const _BackupTile({required this.backup});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: const Icon(Icons.archive_outlined),
      title: Text(backup.filename),
      subtitle: Text('${backup.formattedDate} - ${backup.formattedSize}'),
      trailing: IconButton(
        icon: const Icon(Icons.share_outlined),
        onPressed: () async {
          await Share.shareXFiles([XFile(backup.path)]);
        },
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
