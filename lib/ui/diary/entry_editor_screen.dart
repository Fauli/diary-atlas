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
