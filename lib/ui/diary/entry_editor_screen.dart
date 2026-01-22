import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../domain/entry.dart';
import '../../main.dart' show backupServiceProvider;
import 'diary_screen.dart' show entryRepositoryProvider, placementServiceProvider;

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

  bool _isSaving = false;

  bool get _isEditing => widget.entry != null;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.entry?.title ?? '');
    _bodyController = TextEditingController(text: widget.entry?.body ?? '');
    _tagsController =
        TextEditingController(text: widget.entry?.tags.join(', ') ?? '');
    _valence = widget.entry?.mood.valence ?? 0.0;
    _arousal = widget.entry?.mood.arousal ?? 0.0;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _bodyController.dispose();
    _tagsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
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

            // Photos placeholder
            OutlinedButton.icon(
              onPressed: () {
                // TODO: Implement photo picker
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Photo picker coming soon')),
                );
              },
              icon: const Icon(Icons.add_photo_alternate_outlined),
              label: const Text('Add Photos'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _save() async {
    setState(() => _isSaving = true);

    try {
      final repository = ref.read(entryRepositoryProvider);
      final placementService = ref.read(placementServiceProvider);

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

      if (_isEditing) {
        // Update existing entry
        final updated = widget.entry!.copyWith(
          title: _titleController.text.isEmpty ? null : _titleController.text,
          body: _bodyController.text.isEmpty ? null : _bodyController.text,
          mood: mood,
          tags: tags,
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
          id: const Uuid().v4(),
          occurredAt: DateTime.now(),
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
          title: _titleController.text.isEmpty ? null : _titleController.text,
          body: _bodyController.text.isEmpty ? null : _bodyController.text,
          mood: mood,
          tags: tags,
        );
        await repository.create(entry);

        // Place entry in the atlas
        await placementService.placeEntry(entry);
      }

      // Record change for automatic backup
      ref.read(backupServiceProvider).recordChange();

      if (mounted) {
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
      final repository = ref.read(entryRepositoryProvider);
      await repository.delete(widget.entry!.id);

      // Record change for automatic backup
      ref.read(backupServiceProvider).recordChange();

      if (mounted) {
        Navigator.of(context).pop();
      }
    }
  }
}

/// 2D mood picker using valence (x) and arousal (y).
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

    return Container(
      height: 200,
      decoration: BoxDecoration(
        border: Border.all(color: theme.colorScheme.outline),
        borderRadius: BorderRadius.circular(12),
      ),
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
                markerColor: theme.colorScheme.primary,
              ),
            ),
          );
        },
      ),
    );
  }
}

class _MoodPickerPainter extends CustomPainter {
  final double valence;
  final double arousal;
  final Color markerColor;

  _MoodPickerPainter({
    required this.valence,
    required this.arousal,
    required this.markerColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;

    // Draw gradient background
    final rect = Rect.fromLTWH(0, 0, size.width, size.height);
    paint.shader = const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        Color(0xFFFFA726), // Excited/Angry (high arousal, varies valence)
        Color(0xFFFFEB3B), // Happy (high arousal, positive valence)
        Color(0xFF66BB6A), // Content (low arousal, positive valence)
        Color(0xFF42A5F5), // Calm (low arousal, neutral)
        Color(0xFF7E57C2), // Sad (low arousal, negative valence)
      ],
    ).createShader(rect);
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(12)),
      paint,
    );

    // Draw axis labels
    final textStyle = TextStyle(
      color: Colors.white.withValues(alpha: 0.8),
      fontSize: 10,
    );

    // Draw marker
    final x = ((valence + 1) / 2) * size.width;
    final y = ((1 - arousal) / 2) * size.height;

    // Outer circle (white border)
    paint
      ..shader = null
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    canvas.drawCircle(Offset(x, y), 12, paint);

    // Inner circle (filled)
    paint
      ..color = markerColor
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(x, y), 10, paint);

    // Draw labels
    _drawLabel(canvas, 'Excited', Offset(size.width / 2, 12), textStyle);
    _drawLabel(canvas, 'Calm', Offset(size.width / 2, size.height - 12), textStyle);
    _drawLabel(canvas, 'Sad', const Offset(20, 0), textStyle, rotated: true, yOffset: size.height / 2);
    _drawLabel(canvas, 'Happy', Offset(size.width - 20, 0), textStyle, rotated: true, yOffset: size.height / 2);
  }

  void _drawLabel(Canvas canvas, String text, Offset offset, TextStyle style,
      {bool rotated = false, double yOffset = 0}) {
    final textSpan = TextSpan(text: text, style: style);
    final textPainter = TextPainter(
      text: textSpan,
      textDirection: TextDirection.ltr,
    );
    textPainter.layout();

    if (rotated) {
      canvas.save();
      canvas.translate(offset.dx, yOffset);
      canvas.rotate(-3.14159 / 2);
      textPainter.paint(canvas, Offset(-textPainter.width / 2, 0));
      canvas.restore();
    } else {
      textPainter.paint(
        canvas,
        Offset(offset.dx - textPainter.width / 2, offset.dy - textPainter.height / 2),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _MoodPickerPainter oldDelegate) {
    return valence != oldDelegate.valence ||
        arousal != oldDelegate.arousal ||
        markerColor != oldDelegate.markerColor;
  }
}
