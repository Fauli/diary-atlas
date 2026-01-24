import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../domain/entry.dart';
import '../../main.dart' show backupServiceProvider, widgetServiceProvider;
import 'diary_screen.dart'
    show entryRepositoryProvider, photoServiceProvider, placementServiceProvider;

/// Screen for creating or editing a diary entry.
class EntryEditorScreen extends ConsumerStatefulWidget {
  final Entry? entry;

  const EntryEditorScreen({super.key, this.entry});

  @override
  ConsumerState<EntryEditorScreen> createState() => _EntryEditorScreenState();
}

class _EntryEditorScreenState extends ConsumerState<EntryEditorScreen> {
  late TextEditingController _titleController;
  late TextEditingController _bodyController;
  late TextEditingController _tagsController;

  late double _valence;
  late double _arousal;
  late bool _isPersonal;
  late DateTime _occurredAt;

  bool _isSaving = false;
  bool _isImportingPhotos = false;
  late bool _isViewMode;

  // Photos management
  // Existing photos from the entry (already saved)
  late List<Photo> _existingPhotos;
  // Photos to be removed on save
  final List<Photo> _photosToRemove = [];
  // New photos to be imported on save (local file paths)
  final List<String> _pendingPhotoPaths = [];

  // Track original values for unsaved changes detection
  late String _originalTitle;
  late String _originalBody;
  late String _originalTags;
  late double _originalValence;
  late double _originalArousal;
  late bool _originalIsPersonal;
  late DateTime _originalOccurredAt;

  bool get _isEditing => widget.entry != null;

  /// Returns true if any field has been modified from its original value.
  bool get _hasUnsavedChanges {
    if (_titleController.text != _originalTitle) return true;
    if (_bodyController.text != _originalBody) return true;
    if (_tagsController.text != _originalTags) return true;
    if (_valence != _originalValence) return true;
    if (_arousal != _originalArousal) return true;
    if (_isPersonal != _originalIsPersonal) return true;
    if (_occurredAt != _originalOccurredAt) return true;
    if (_pendingPhotoPaths.isNotEmpty) return true;
    if (_photosToRemove.isNotEmpty) return true;
    return false;
  }

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.entry?.title ?? '');
    _bodyController = TextEditingController(text: widget.entry?.body ?? '');
    _tagsController =
        TextEditingController(text: widget.entry?.tags.join(', ') ?? '');
    _valence = widget.entry?.mood.valence ?? 0.0;
    _arousal = widget.entry?.mood.arousal ?? 0.0;
    _isPersonal = widget.entry?.isPersonal ?? false;
    _occurredAt = widget.entry?.occurredAt ?? DateTime.now();
    _existingPhotos = List.from(widget.entry?.photos ?? []);

    // Store original values
    _originalTitle = _titleController.text;
    _originalBody = _bodyController.text;
    _originalTags = _tagsController.text;
    _originalValence = _valence;
    _originalArousal = _arousal;
    _originalIsPersonal = _isPersonal;
    _originalOccurredAt = _occurredAt;

    // Start in view mode when editing an existing entry
    _isViewMode = widget.entry != null;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _bodyController.dispose();
    _tagsController.dispose();
    super.dispose();
  }

  Future<bool> _onWillPop() async {
    if (!_hasUnsavedChanges) return true;

    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Discard changes?'),
        content: const Text(
          'You have unsaved changes. Are you sure you want to leave?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Keep editing'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Discard'),
          ),
        ],
      ),
    );

    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // View mode for existing entries
    if (_isViewMode && widget.entry != null) {
      return _buildViewMode(context, theme);
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final shouldPop = await _onWillPop();
        if (shouldPop && context.mounted) {
          Navigator.of(context).pop();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(_isEditing ? 'Edit Entry' : 'New Entry'),
          actions: [
            if (_isEditing)
              IconButton(
                icon: const Icon(Icons.delete_outline),
                onPressed: _confirmDelete,
              ),
            TextButton(
              onPressed: _isSaving ? null : _save,
              child: _isSaving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Save'),
            ),
          ],
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Mood picker
              Text(
                'How are you feeling?',
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              _MoodPicker(
                valence: _valence,
                arousal: _arousal,
                onChanged: (v, a) {
                  setState(() {
                    _valence = v;
                    _arousal = a;
                  });
                },
              ),
              const SizedBox(height: 24),

              // Date/Time picker
              _DateTimePicker(
                dateTime: _occurredAt,
                onChanged: (dt) => setState(() => _occurredAt = dt),
              ),
              const SizedBox(height: 24),

              // Title
              TextField(
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: 'Title (optional)',
                  border: OutlineInputBorder(),
                ),
                textCapitalization: TextCapitalization.sentences,
              ),
              const SizedBox(height: 16),

              // Body
              TextField(
                controller: _bodyController,
                decoration: const InputDecoration(
                  labelText: 'What happened today?',
                  border: OutlineInputBorder(),
                  alignLabelWithHint: true,
                ),
                maxLines: 8,
                textCapitalization: TextCapitalization.sentences,
              ),
              const SizedBox(height: 16),

              // Tags
              TextField(
                controller: _tagsController,
                decoration: const InputDecoration(
                  labelText: 'Tags (comma-separated)',
                  border: OutlineInputBorder(),
                  hintText: 'e.g., work, family, travel',
                ),
              ),
              const SizedBox(height: 16),

              // Personal toggle
              SwitchListTile(
                value: _isPersonal,
                onChanged: (value) {
                  setState(() => _isPersonal = value);
                },
                title: const Text('Personal'),
                subtitle: const Text('Hide from widgets and public surfaces'),
                secondary: Icon(
                  _isPersonal ? Icons.lock : Icons.lock_open_outlined,
                  color: _isPersonal ? Theme.of(context).colorScheme.primary : null,
                ),
                contentPadding: EdgeInsets.zero,
              ),
              const SizedBox(height: 16),

              // Photos section
              _PhotosSection(
                existingPhotos: _existingPhotos,
                photosToRemove: _photosToRemove,
                pendingPhotoPaths: _pendingPhotoPaths,
                isImporting: _isImportingPhotos,
                onAddPhotos: _pickPhotos,
                onRemoveExisting: _removeExistingPhoto,
                onRemovePending: _removePendingPhoto,
                onViewPhoto: _viewPhoto,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickPhotos() async {
    setState(() => _isImportingPhotos = true);

    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        allowMultiple: true,
        withData: false,
        withReadStream: false,
      );

      if (result != null && result.files.isNotEmpty) {
        final newPaths = result.files
            .where((file) => file.path != null)
            .map((file) => file.path!)
            .toList();

        setState(() {
          _pendingPhotoPaths.addAll(newPaths);
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error picking photos: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isImportingPhotos = false);
      }
    }
  }

  void _removeExistingPhoto(Photo photo) {
    setState(() {
      _photosToRemove.add(photo);
    });
  }

  void _removePendingPhoto(String path) {
    setState(() {
      _pendingPhotoPaths.remove(path);
    });
  }

  void _viewPhoto(String path, {bool isExisting = false}) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => _PhotoViewerScreen(
          photoPath: path,
          isExisting: isExisting,
        ),
      ),
    );
  }

  Future<void> _save() async {
    setState(() => _isSaving = true);

    try {
      final repository = ref.read(entryRepositoryProvider);
      final placementService = ref.read(placementServiceProvider);
      final photoService = ref.read(photoServiceProvider);

      // Parse tags
      final tags = _tagsController.text
          .split(',')
          .map((t) => t.trim())
          .where((t) => t.isNotEmpty)
          .toList();

      final mood = Mood(
        valence: _valence,
        arousal: _arousal,
      );

      // Determine entry ID (existing or new)
      final entryId = widget.entry?.id ?? const Uuid().v4();

      // Import pending photos and track errors
      final importedPhotos = <Photo>[];
      final importErrors = <String>[];
      for (final path in _pendingPhotoPaths) {
        try {
          final photoPaths = await photoService.importPhoto(path, entryId);
          importedPhotos.add(Photo(
            id: photoPaths.id,
            path: photoPaths.path,
            thumbPath: photoPaths.thumbPath,
            width: photoPaths.width,
            height: photoPaths.height,
          ));
        } catch (e) {
          // Collect error for user feedback
          final filename = path.split('/').last;
          importErrors.add(filename);
          debugPrint('Failed to import photo: $e');
        }
      }

      // Build final photos list: existing minus removed plus imported
      final finalPhotos = <Photo>[
        ..._existingPhotos.where((p) => !_photosToRemove.contains(p)),
        ...importedPhotos,
      ];

      // Delete removed photos from storage
      for (final photo in _photosToRemove) {
        try {
          await photoService.deletePhoto(photo.path, photo.thumbPath);
        } catch (e) {
          debugPrint('Failed to delete photo: $e');
        }
      }

      if (_isEditing) {
        // Update existing entry
        final updated = widget.entry!.copyWith(
          title: _titleController.text.isEmpty ? null : _titleController.text,
          body: _bodyController.text.isEmpty ? null : _bodyController.text,
          mood: mood,
          tags: tags,
          photos: finalPhotos,
          isPersonal: _isPersonal,
          occurredAt: _occurredAt,
        );
        await repository.update(updated);

        // Re-place entry if mood or tags changed significantly
        if (updated.mood != widget.entry!.mood ||
            updated.tags.toSet() != widget.entry!.tags.toSet()) {
          await placementService.replaceEntry(updated);
        }
      } else {
        // Create new entry
        final entry = Entry(
          id: entryId,
          occurredAt: _occurredAt,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
          title: _titleController.text.isEmpty ? null : _titleController.text,
          body: _bodyController.text.isEmpty ? null : _bodyController.text,
          mood: mood,
          tags: tags,
          photos: finalPhotos,
          isPersonal: _isPersonal,
        );
        await repository.create(entry);

        // Place entry in the atlas
        await placementService.placeEntry(entry);
      }

      // Record change for automatic backup
      ref.read(backupServiceProvider).recordChange();

      // Update home screen widget
      ref.read(widgetServiceProvider).updateWidget();

      if (mounted) {
        // Show error summary if any photos failed to import
        if (importErrors.isNotEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                importErrors.length == 1
                    ? '1 photo failed to import'
                    : '${importErrors.length} photos failed to import',
              ),
              duration: const Duration(seconds: 4),
            ),
          );
        }
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Entry'),
        content: const Text('Are you sure you want to delete this entry?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      // Store entry data before deletion for undo
      final deletedEntry = widget.entry!;
      final repository = ref.read(entryRepositoryProvider);

      // Delete the entry
      await repository.delete(deletedEntry.id);

      // Record change for automatic backup
      ref.read(backupServiceProvider).recordChange();

      // Update home screen widget
      ref.read(widgetServiceProvider).updateWidget();

      if (mounted) {
        // Pop back to diary
        Navigator.of(context).pop();

        // Show snackbar with undo option
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Entry deleted'),
            duration: const Duration(seconds: 5),
            action: SnackBarAction(
              label: 'Undo',
              onPressed: () async {
                // Re-create the entry
                await repository.create(deletedEntry);
                ref.read(backupServiceProvider).recordChange();
                ref.read(widgetServiceProvider).updateWidget();
              },
            ),
          ),
        );
      }
    }
  }

  /// Builds the read-only view mode for an existing entry.
  Widget _buildViewMode(BuildContext context, ThemeData theme) {
    final entry = widget.entry!;

    return Scaffold(
      appBar: AppBar(
        title: Text(entry.title ?? _formatViewDate(entry.occurredAt)),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            tooltip: 'Edit',
            onPressed: () => setState(() => _isViewMode = false),
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            tooltip: 'Delete',
            onPressed: _confirmDelete,
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Photos at the top if present
            if (entry.photos.isNotEmpty)
              _PhotoCarousel(
                photos: entry.photos,
                onPhotoTap: (path) => _viewPhoto(path, isExisting: true),
              ),

            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Date and mood row
                  Row(
                    children: [
                      Icon(
                        Icons.calendar_today_outlined,
                        size: 16,
                        color: theme.colorScheme.outline,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        _formatViewDateFull(entry.occurredAt),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.outline,
                        ),
                      ),
                      const Spacer(),
                      // Mood indicator
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: _getMoodColor(entry.mood.valence, entry.mood.arousal)
                              .withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _getMoodEmoji(entry.mood.valence, entry.mood.arousal),
                              style: const TextStyle(fontSize: 14),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              _getMoodLabel(entry.mood.valence, entry.mood.arousal),
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: _getMoodColor(entry.mood.valence, entry.mood.arousal),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  // Personal badge
                  if (entry.isPersonal) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primaryContainer,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.lock,
                            size: 14,
                            color: theme.colorScheme.onPrimaryContainer,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Personal',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: theme.colorScheme.onPrimaryContainer,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  // Title
                  if (entry.title != null && entry.title!.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Text(
                      entry.title!,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],

                  // Body
                  if (entry.body != null && entry.body!.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(
                      entry.body!,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        height: 1.6,
                      ),
                    ),
                  ],

                  // Tags
                  if (entry.tags.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: entry.tags.map((tag) {
                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Text(
                            '#$tag',
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],

                  const SizedBox(height: 32),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatViewDate(DateTime date) {
    final months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${months[date.month - 1]} ${date.day}, ${date.year}';
  }

  String _formatViewDateFull(DateTime date) {
    final months = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
    ];
    final weekdays = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    final weekday = weekdays[date.weekday - 1];
    return '$weekday, ${months[date.month - 1]} ${date.day}, ${date.year}';
  }

  String _getMoodLabel(double v, double a) {
    if (v >= 0.3 && a >= 0.3) return 'Excited';
    if (v >= 0.3 && a >= 0) return 'Happy';
    if (v >= 0.3 && a >= -0.3) return 'Content';
    if (v >= 0.3) return 'Relaxed';
    if (v >= 0 && a >= 0.3) return 'Alert';
    if (v >= 0 && a >= -0.3) return 'Neutral';
    if (v >= 0) return 'Calm';
    if (v >= -0.3 && a >= 0.3) return 'Tense';
    if (v >= -0.3 && a >= 0) return 'Uneasy';
    if (v >= -0.3 && a >= -0.3) return 'Bored';
    if (v >= -0.3) return 'Tired';
    if (a >= 0.3) return 'Anxious';
    if (a >= 0) return 'Frustrated';
    if (a >= -0.3) return 'Sad';
    return 'Depressed';
  }

  String _getMoodEmoji(double v, double a) {
    if (v >= 0.3 && a >= 0.3) return '🤩';
    if (v >= 0.3 && a >= 0) return '😊';
    if (v >= 0.3 && a >= -0.3) return '😌';
    if (v >= 0.3) return '😴';
    if (v >= 0 && a >= 0.3) return '😯';
    if (v >= 0 && a >= -0.3) return '😐';
    if (v >= 0) return '🙂';
    if (v >= -0.3 && a >= 0.3) return '😬';
    if (v >= -0.3 && a >= 0) return '😕';
    if (v >= -0.3 && a >= -0.3) return '😑';
    if (v >= -0.3) return '😪';
    if (a >= 0.3) return '😰';
    if (a >= 0) return '😤';
    if (a >= -0.3) return '😔';
    return '😢';
  }

  Color _getMoodColor(double v, double a) {
    final hue = ((v + 1) / 2 * 120 + 180) % 360;
    final saturation = 0.5 + (a.abs() * 0.3);
    const lightness = 0.45;
    return HSLColor.fromAHSL(1, hue, saturation, lightness).toColor();
  }
}

/// 2D mood picker using valence (x) and arousal (y).
/// Beautiful, intuitive design with quadrant labels and smooth interactions.
class _MoodPicker extends StatelessWidget {
  final double valence;
  final double arousal;
  final void Function(double valence, double arousal) onChanged;

  const _MoodPicker({
    required this.valence,
    required this.arousal,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // Get current mood description
    final moodLabel = _getMoodLabel(valence, arousal);
    final moodEmoji = _getMoodEmoji(valence, arousal);

    return Column(
      children: [
        // Current mood indicator
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: _getMoodColor(valence, arousal).withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: _getMoodColor(valence, arousal).withValues(alpha: 0.3),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(moodEmoji, style: const TextStyle(fontSize: 22)),
              const SizedBox(width: 8),
              Text(
                moodLabel,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: _getMoodColor(valence, arousal),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Mood picker grid
        Container(
          height: 220,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.06),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth;
                final height = constraints.maxHeight;

                return GestureDetector(
                  onPanUpdate: (details) {
                    final newValence =
                        ((details.localPosition.dx / width) * 2 - 1).clamp(-1.0, 1.0);
                    final newArousal =
                        (1 - (details.localPosition.dy / height) * 2).clamp(-1.0, 1.0);
                    onChanged(newValence, newArousal);
                  },
                  onTapDown: (details) {
                    final newValence =
                        ((details.localPosition.dx / width) * 2 - 1).clamp(-1.0, 1.0);
                    final newArousal =
                        (1 - (details.localPosition.dy / height) * 2).clamp(-1.0, 1.0);
                    onChanged(newValence, newArousal);
                  },
                  child: CustomPaint(
                    size: Size(width, height),
                    painter: _MoodPickerPainter(
                      valence: valence,
                      arousal: arousal,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  String _getMoodLabel(double v, double a) {
    if (v >= 0.3 && a >= 0.3) return 'Excited';
    if (v >= 0.3 && a >= 0) return 'Happy';
    if (v >= 0.3 && a >= -0.3) return 'Content';
    if (v >= 0.3) return 'Relaxed';
    if (v >= 0 && a >= 0.3) return 'Alert';
    if (v >= 0 && a >= -0.3) return 'Neutral';
    if (v >= 0) return 'Calm';
    if (v >= -0.3 && a >= 0.3) return 'Tense';
    if (v >= -0.3 && a >= 0) return 'Uneasy';
    if (v >= -0.3 && a >= -0.3) return 'Bored';
    if (v >= -0.3) return 'Tired';
    if (a >= 0.3) return 'Anxious';
    if (a >= 0) return 'Frustrated';
    if (a >= -0.3) return 'Sad';
    return 'Depressed';
  }

  String _getMoodEmoji(double v, double a) {
    if (v >= 0.3 && a >= 0.3) return '🤩';
    if (v >= 0.3 && a >= 0) return '😊';
    if (v >= 0.3 && a >= -0.3) return '😌';
    if (v >= 0.3) return '😴';
    if (v >= 0 && a >= 0.3) return '😯';
    if (v >= 0 && a >= -0.3) return '😐';
    if (v >= 0) return '🙂';
    if (v >= -0.3 && a >= 0.3) return '😬';
    if (v >= -0.3 && a >= 0) return '😕';
    if (v >= -0.3 && a >= -0.3) return '😑';
    if (v >= -0.3) return '😪';
    if (a >= 0.3) return '😰';
    if (a >= 0) return '😤';
    if (a >= -0.3) return '😔';
    return '😢';
  }

  Color _getMoodColor(double v, double a) {
    // Map mood to colors using HSL
    final hue = ((v + 1) / 2 * 120 + 180) % 360; // Cool to warm
    final saturation = 0.5 + (a.abs() * 0.3);
    final lightness = 0.45;
    return HSLColor.fromAHSL(1, hue, saturation, lightness).toColor();
  }
}

class _MoodPickerPainter extends CustomPainter {
  final double valence;
  final double arousal;

  _MoodPickerPainter({
    required this.valence,
    required this.arousal,
  });

  // Quadrant colors - soft, calming palette
  static const _topLeft = Color(0xFFFFB5B5);     // Anxious - soft coral
  static const _topRight = Color(0xFFFFE0A3);    // Happy - soft yellow
  static const _bottomLeft = Color(0xFFD4B5FF);  // Sad - soft purple
  static const _bottomRight = Color(0xFFB5E0FF); // Calm - soft blue

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;

    // Draw four quadrants with smooth gradients
    final halfW = size.width / 2;
    final halfH = size.height / 2;

    // Top-left quadrant (Anxious/Tense)
    paint.shader = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [_topLeft, _topLeft.withValues(alpha: 0.7)],
    ).createShader(Rect.fromLTWH(0, 0, halfW, halfH));
    canvas.drawRect(Rect.fromLTWH(0, 0, halfW, halfH), paint);

    // Top-right quadrant (Happy/Excited)
    paint.shader = LinearGradient(
      begin: Alignment.topRight,
      end: Alignment.bottomLeft,
      colors: [_topRight, _topRight.withValues(alpha: 0.7)],
    ).createShader(Rect.fromLTWH(halfW, 0, halfW, halfH));
    canvas.drawRect(Rect.fromLTWH(halfW, 0, halfW, halfH), paint);

    // Bottom-left quadrant (Sad/Depressed)
    paint.shader = LinearGradient(
      begin: Alignment.bottomLeft,
      end: Alignment.topRight,
      colors: [_bottomLeft, _bottomLeft.withValues(alpha: 0.7)],
    ).createShader(Rect.fromLTWH(0, halfH, halfW, halfH));
    canvas.drawRect(Rect.fromLTWH(0, halfH, halfW, halfH), paint);

    // Bottom-right quadrant (Calm/Relaxed)
    paint.shader = LinearGradient(
      begin: Alignment.bottomRight,
      end: Alignment.topLeft,
      colors: [_bottomRight, _bottomRight.withValues(alpha: 0.7)],
    ).createShader(Rect.fromLTWH(halfW, halfH, halfW, halfH));
    canvas.drawRect(Rect.fromLTWH(halfW, halfH, halfW, halfH), paint);

    // Draw soft center blend for smooth transitions
    final centerRect = Rect.fromCenter(
      center: Offset(halfW, halfH),
      width: size.width * 0.5,
      height: size.height * 0.5,
    );
    paint.shader = RadialGradient(
      colors: [
        Colors.white.withValues(alpha: 0.3),
        Colors.white.withValues(alpha: 0.0),
      ],
    ).createShader(centerRect);
    canvas.drawOval(centerRect, paint);
    paint.shader = null;

    // Draw subtle grid lines
    final gridPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.25)
      ..strokeWidth = 1;
    canvas.drawLine(Offset(halfW, 0), Offset(halfW, size.height), gridPaint);
    canvas.drawLine(Offset(0, halfH), Offset(size.width, halfH), gridPaint);

    // Draw quadrant labels
    _drawQuadrantLabel(canvas, '😰', 'Anxious', Offset(halfW * 0.5, halfH * 0.35));
    _drawQuadrantLabel(canvas, '😊', 'Happy', Offset(halfW * 1.5, halfH * 0.35));
    _drawQuadrantLabel(canvas, '😔', 'Sad', Offset(halfW * 0.5, halfH * 1.65));
    _drawQuadrantLabel(canvas, '😌', 'Calm', Offset(halfW * 1.5, halfH * 1.65));

    // Draw marker
    final x = ((valence + 1) / 2) * size.width;
    final y = ((1 - arousal) / 2) * size.height;

    // Marker shadow
    paint
      ..color = Colors.black.withValues(alpha: 0.15)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
    canvas.drawCircle(Offset(x + 2, y + 2), 16, paint);
    paint.maskFilter = null;

    // Marker outer glow
    paint.color = Colors.white.withValues(alpha: 0.5);
    canvas.drawCircle(Offset(x, y), 20, paint);

    // Marker outer ring
    paint
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    canvas.drawCircle(Offset(x, y), 16, paint);

    // Marker inner fill (mood-colored)
    final markerColor = _getMarkerColor(valence, arousal);
    paint
      ..color = markerColor
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(x, y), 14, paint);

    // Marker highlight
    paint.color = Colors.white.withValues(alpha: 0.4);
    canvas.drawCircle(Offset(x - 4, y - 4), 5, paint);
  }

  void _drawQuadrantLabel(Canvas canvas, String emoji, String label, Offset center) {
    // Draw emoji
    final emojiPainter = TextPainter(
      text: TextSpan(
        text: emoji,
        style: const TextStyle(fontSize: 24),
      ),
      textDirection: TextDirection.ltr,
    );
    emojiPainter.layout();
    emojiPainter.paint(
      canvas,
      Offset(center.dx - emojiPainter.width / 2, center.dy - emojiPainter.height / 2 - 10),
    );

    // Draw label
    final labelPainter = TextPainter(
      text: TextSpan(
        text: label,
        style: TextStyle(
          color: Colors.black.withValues(alpha: 0.5),
          fontSize: 11,
          fontWeight: FontWeight.w500,
          letterSpacing: 0.3,
        ),
      ),
      textDirection: TextDirection.ltr,
    );
    labelPainter.layout();
    labelPainter.paint(
      canvas,
      Offset(center.dx - labelPainter.width / 2, center.dy + 12),
    );
  }

  Color _getMarkerColor(double v, double a) {
    // Blend quadrant colors based on position
    final tWeight = ((1 - a) / 2).clamp(0.0, 1.0); // 0=top, 1=bottom
    final rWeight = ((v + 1) / 2).clamp(0.0, 1.0); // 0=left, 1=right

    final topColor = Color.lerp(_topLeft, _topRight, rWeight)!;
    final bottomColor = Color.lerp(_bottomLeft, _bottomRight, rWeight)!;
    final blendedColor = Color.lerp(topColor, bottomColor, tWeight)!;

    // Make it slightly more saturated for the marker
    final hsl = HSLColor.fromColor(blendedColor);
    return hsl.withSaturation((hsl.saturation * 1.3).clamp(0.0, 1.0))
        .withLightness((hsl.lightness * 0.9).clamp(0.0, 1.0))
        .toColor();
  }

  @override
  bool shouldRepaint(covariant _MoodPickerPainter oldDelegate) {
    return valence != oldDelegate.valence || arousal != oldDelegate.arousal;
  }
}

/// Date/Time picker for entry occurrence date.
class _DateTimePicker extends StatelessWidget {
  final DateTime dateTime;
  final void Function(DateTime) onChanged;

  const _DateTimePicker({
    required this.dateTime,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'When did this happen?',
          style: theme.textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            // Date button
            Expanded(
              child: _DateTimeButton(
                icon: Icons.calendar_today_outlined,
                label: _formatDate(dateTime),
                onTap: () => _pickDate(context),
              ),
            ),
            const SizedBox(width: 12),
            // Time button
            Expanded(
              child: _DateTimeButton(
                icon: Icons.access_time_outlined,
                label: _formatTime(dateTime),
                onTap: () => _pickTime(context),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _pickDate(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: dateTime,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (picked != null) {
      onChanged(DateTime(
        picked.year,
        picked.month,
        picked.day,
        dateTime.hour,
        dateTime.minute,
      ));
    }
  }

  Future<void> _pickTime(BuildContext context) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(dateTime),
    );
    if (picked != null) {
      onChanged(DateTime(
        dateTime.year,
        dateTime.month,
        dateTime.day,
        picked.hour,
        picked.minute,
      ));
    }
  }

  String _formatDate(DateTime dt) {
    final months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${months[dt.month - 1]} ${dt.day}, ${dt.year}';
  }

  String _formatTime(DateTime dt) {
    final hour = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final minute = dt.minute.toString().padLeft(2, '0');
    final period = dt.hour < 12 ? 'AM' : 'PM';
    return '$hour:$minute $period';
  }
}

/// Button used in the date/time picker.
class _DateTimeButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _DateTimeButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: theme.colorScheme.outline.withValues(alpha: 0.3),
          ),
          color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 20,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: theme.textTheme.bodyLarge?.copyWith(
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            Icon(
              Icons.arrow_drop_down,
              color: theme.colorScheme.outline,
            ),
          ],
        ),
      ),
    );
  }
}

/// Photo carousel with page indicator for view mode.
class _PhotoCarousel extends StatefulWidget {
  final List<Photo> photos;
  final void Function(String path) onPhotoTap;

  const _PhotoCarousel({
    required this.photos,
    required this.onPhotoTap,
  });

  @override
  State<_PhotoCarousel> createState() => _PhotoCarouselState();
}

class _PhotoCarouselState extends State<_PhotoCarousel> {
  int _currentPage = 0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final photoCount = widget.photos.length;

    return SizedBox(
      height: 250,
      child: Stack(
        children: [
          // Photo PageView
          PageView.builder(
            itemCount: photoCount,
            onPageChanged: (index) => setState(() => _currentPage = index),
            itemBuilder: (context, index) {
              final photo = widget.photos[index];
              return GestureDetector(
                onTap: () => widget.onPhotoTap(photo.path),
                child: Image.file(
                  File(photo.path),
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stack) => Container(
                    color: theme.colorScheme.surfaceContainerHighest,
                    child: Icon(
                      Icons.broken_image_outlined,
                      size: 48,
                      color: theme.colorScheme.outline,
                    ),
                  ),
                ),
              );
            },
          ),

          // Photo counter badge (top right)
          if (photoCount > 1)
            Positioned(
              top: 12,
              right: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.photo_library_outlined,
                      size: 14,
                      color: Colors.white,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '${_currentPage + 1} / $photoCount',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // Dot indicators (bottom center)
          if (photoCount > 1)
            Positioned(
              bottom: 12,
              left: 0,
              right: 0,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(photoCount, (index) {
                  final isActive = index == _currentPage;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: isActive ? 8 : 6,
                    height: isActive ? 8 : 6,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isActive
                          ? Colors.white
                          : Colors.white.withValues(alpha: 0.5),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.3),
                          blurRadius: 2,
                        ),
                      ],
                    ),
                  );
                }),
              ),
            ),
        ],
      ),
    );
  }
}

/// Photos section with grid display and add button.
class _PhotosSection extends StatelessWidget {
  final List<Photo> existingPhotos;
  final List<Photo> photosToRemove;
  final List<String> pendingPhotoPaths;
  final bool isImporting;
  final VoidCallback onAddPhotos;
  final void Function(Photo) onRemoveExisting;
  final void Function(String) onRemovePending;
  final void Function(String, {bool isExisting}) onViewPhoto;

  const _PhotosSection({
    required this.existingPhotos,
    required this.photosToRemove,
    required this.pendingPhotoPaths,
    required this.isImporting,
    required this.onAddPhotos,
    required this.onRemoveExisting,
    required this.onRemovePending,
    required this.onViewPhoto,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // Filter out photos marked for removal
    final visibleExisting =
        existingPhotos.where((p) => !photosToRemove.contains(p)).toList();
    final hasPhotos = visibleExisting.isNotEmpty || pendingPhotoPaths.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section header
        Row(
          children: [
            Icon(
              Icons.photo_library_outlined,
              size: 20,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: 8),
            Text(
              'Photos',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w500,
              ),
            ),
            if (hasPhotos) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${visibleExisting.length + pendingPhotoPaths.length}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onPrimaryContainer,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 12),

        // Photo grid
        if (hasPhotos) ...[
          SizedBox(
            height: 100,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                // Existing photos
                ...visibleExisting.map((photo) => _PhotoThumbnail(
                      key: ValueKey(photo.id),
                      imagePath: photo.thumbPath,
                      isExisting: true,
                      onTap: () => onViewPhoto(photo.path, isExisting: true),
                      onRemove: () => onRemoveExisting(photo),
                    )),
                // Pending photos
                ...pendingPhotoPaths.map((path) => _PhotoThumbnail(
                      key: ValueKey(path),
                      imagePath: path,
                      isExisting: false,
                      onTap: () => onViewPhoto(path, isExisting: false),
                      onRemove: () => onRemovePending(path),
                    )),
                // Add button
                _AddPhotoButton(
                  onTap: isImporting ? null : onAddPhotos,
                  isLoading: isImporting,
                ),
              ],
            ),
          ),
        ] else ...[
          // Empty state with add button
          _EmptyPhotosState(
            onAddPhotos: isImporting ? null : onAddPhotos,
            isLoading: isImporting,
          ),
        ],
      ],
    );
  }
}

class _PhotoThumbnail extends StatelessWidget {
  final String imagePath;
  final bool isExisting;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  const _PhotoThumbnail({
    super.key,
    required this.imagePath,
    required this.isExisting,
    required this.onTap,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Stack(
        children: [
          // Photo
          GestureDetector(
            onTap: onTap,
            child: Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.file(
                  File(imagePath),
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stack) => Container(
                    color: theme.colorScheme.surfaceContainerHighest,
                    child: Icon(
                      Icons.broken_image_outlined,
                      color: theme.colorScheme.outline,
                    ),
                  ),
                ),
              ),
            ),
          ),

          // Remove button
          Positioned(
            top: 4,
            right: 4,
            child: GestureDetector(
              onTap: onRemove,
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.6),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.close,
                  size: 16,
                  color: Colors.white,
                ),
              ),
            ),
          ),

          // "New" badge for pending photos
          if (!isExisting)
            Positioned(
              bottom: 4,
              left: 4,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'New',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onPrimary,
                    fontWeight: FontWeight.w600,
                    fontSize: 9,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _AddPhotoButton extends StatelessWidget {
  final VoidCallback? onTap;
  final bool isLoading;

  const _AddPhotoButton({required this.onTap, required this.isLoading});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 100,
        height: 100,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: theme.colorScheme.outline.withValues(alpha: 0.3),
            width: 1.5,
            style: BorderStyle.solid,
          ),
          color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
        ),
        child: isLoading
            ? const Center(
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              )
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.add_photo_alternate_outlined,
                    size: 28,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Add',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _EmptyPhotosState extends StatelessWidget {
  final VoidCallback? onAddPhotos;
  final bool isLoading;

  const _EmptyPhotosState({required this.onAddPhotos, required this.isLoading});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return GestureDetector(
      onTap: onAddPhotos,
      child: Container(
        height: 100,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: theme.colorScheme.outline.withValues(alpha: 0.2),
          ),
          color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
        ),
        child: isLoading
            ? const Center(child: CircularProgressIndicator())
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.add_photo_alternate_outlined,
                    size: 24,
                    color: theme.colorScheme.outline,
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'Add photos to your memory',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.outline,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

/// Full-screen photo viewer.
class _PhotoViewerScreen extends StatelessWidget {
  final String photoPath;
  final bool isExisting;

  const _PhotoViewerScreen({
    required this.photoPath,
    required this.isExisting,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(
          isExisting ? 'Photo' : 'Preview',
          style: const TextStyle(color: Colors.white),
        ),
      ),
      body: Center(
        child: InteractiveViewer(
          minScale: 0.5,
          maxScale: 4.0,
          child: Image.file(
            File(photoPath),
            fit: BoxFit.contain,
            errorBuilder: (context, error, stack) => Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.broken_image_outlined,
                  size: 64,
                  color: theme.colorScheme.outline,
                ),
                const SizedBox(height: 16),
                Text(
                  'Failed to load image',
                  style: TextStyle(color: theme.colorScheme.outline),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
