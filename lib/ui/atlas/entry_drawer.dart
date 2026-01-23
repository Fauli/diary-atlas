import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../domain/entry.dart';
import '../diary/diary_screen.dart';
import '../diary/entry_editor_screen.dart';
import 'why_grouped_sheet.dart';

/// Bottom drawer showing entry details from the atlas.
class EntryDrawer extends ConsumerWidget {
  final String entryId;

  const EntryDrawer({super.key, required this.entryId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repository = ref.watch(entryRepositoryProvider);

    return FutureBuilder<Entry?>(
      future: repository.getById(entryId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SizedBox(
            height: 200,
            child: Center(child: CircularProgressIndicator()),
          );
        }

        final entry = snapshot.data;
        if (entry == null) {
          return const SizedBox(
            height: 200,
            child: Center(child: Text('Entry not found')),
          );
        }

        return _EntryDrawerContent(entry: entry);
      },
    );
  }
}

class _EntryDrawerContent extends StatelessWidget {
  final Entry entry;

  const _EntryDrawerContent({required this.entry});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return DraggableScrollableSheet(
      initialChildSize: 0.4,
      minChildSize: 0.2,
      maxChildSize: 0.85,
      expand: false,
      builder: (context, scrollController) {
        return SingleChildScrollView(
          controller: scrollController,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header with mood and date
                Row(
                  children: [
                    _MoodIndicator(mood: entry.mood),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (entry.title != null)
                            Text(
                              entry.title!,
                              style: theme.textTheme.titleLarge,
                            ),
                          Text(
                            DateFormat('EEEE, MMMM d, yyyy • h:mm a')
                                .format(entry.occurredAt),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.outline,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.edit_outlined),
                      onPressed: () => _editEntry(context),
                    ),
                  ],
                ),
                const Divider(height: 32),

                // Body
                if (entry.body != null && entry.body!.isNotEmpty) ...[
                  Text(
                    entry.body!,
                    style: theme.textTheme.bodyLarge,
                  ),
                  const SizedBox(height: 16),
                ],

                // Tags
                if (entry.tags.isNotEmpty) ...[
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: entry.tags
                        .map((tag) => Chip(
                              label: Text(tag),
                              materialTapTargetSize:
                                  MaterialTapTargetSize.shrinkWrap,
                            ))
                        .toList(),
                  ),
                  const SizedBox(height: 16),
                ],

                // Photos
                if (entry.hasPhotos) ...[
                  Text(
                    'Photos',
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  _PhotoCarousel(photos: entry.photos),
                  const SizedBox(height: 16),
                ],

                // Mood details
                _MoodDetails(mood: entry.mood),

                const SizedBox(height: 16),

                // AI grouping info
                if (entry.atlasPosition?.clusterId != null)
                  _GroupingInfo(entry: entry),

                const SizedBox(height: 32),
              ],
            ),
          ),
        );
      },
    );
  }

  void _editEntry(BuildContext context) {
    Navigator.of(context).pop(); // Close drawer
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => EntryEditorScreen(entry: entry),
      ),
    );
  }
}

class _MoodIndicator extends StatelessWidget {
  final Mood mood;

  const _MoodIndicator({required this.mood});

  @override
  Widget build(BuildContext context) {
    final hue = (mood.valence + 1) * 60;
    final saturation = 0.5 + (mood.arousal + 1) * 0.25;
    final color = HSLColor.fromAHSL(1, hue, saturation, 0.5).toColor();

    final emoji = mood.valence >= 0
        ? (mood.arousal >= 0 ? '😊' : '😌')
        : (mood.arousal >= 0 ? '😤' : '😔');

    return Container(
      width: 56,
      height: 56,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withValues(alpha: 0.2),
        border: Border.all(color: color, width: 3),
      ),
      child: Center(
        child: Text(
          emoji,
          style: const TextStyle(fontSize: 28),
        ),
      ),
    );
  }
}

class _MoodDetails extends StatelessWidget {
  final Mood mood;

  const _MoodDetails({required this.mood});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    String valenceLabel;
    if (mood.valence > 0.3) {
      valenceLabel = 'Positive';
    } else if (mood.valence < -0.3) {
      valenceLabel = 'Negative';
    } else {
      valenceLabel = 'Neutral';
    }

    String arousalLabel;
    if (mood.arousal > 0.3) {
      arousalLabel = 'High energy';
    } else if (mood.arousal < -0.3) {
      arousalLabel = 'Low energy';
    } else {
      arousalLabel = 'Moderate';
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Mood',
            style: theme.textTheme.titleSmall?.copyWith(
              color: theme.colorScheme.primary,
            ),
          ),
          const SizedBox(height: 8),
          if (mood.label != null)
            Text(
              mood.label!,
              style: theme.textTheme.titleMedium,
            ),
          Text(
            '$valenceLabel • $arousalLabel',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.outline,
            ),
          ),
          const SizedBox(height: 12),
          // Visual mood indicator
          SizedBox(
            height: 80,
            child: CustomPaint(
              size: const Size(double.infinity, 80),
              painter: _MoodMapPainter(mood: mood),
            ),
          ),
        ],
      ),
    );
  }
}

class _MoodMapPainter extends CustomPainter {
  final Mood mood;

  _MoodMapPainter({required this.mood});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();

    // Draw quadrants
    final colors = [
      const Color(0xFFFFCDD2), // Anxious (top-left)
      const Color(0xFFC8E6C9), // Happy (top-right)
      const Color(0xFFE1BEE7), // Sad (bottom-left)
      const Color(0xFFBBDEFB), // Calm (bottom-right)
    ];

    // Top-left
    paint.color = colors[0];
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width / 2, size.height / 2), paint);

    // Top-right
    paint.color = colors[1];
    canvas.drawRect(
        Rect.fromLTWH(size.width / 2, 0, size.width / 2, size.height / 2), paint);

    // Bottom-left
    paint.color = colors[2];
    canvas.drawRect(
        Rect.fromLTWH(0, size.height / 2, size.width / 2, size.height / 2), paint);

    // Bottom-right
    paint.color = colors[3];
    canvas.drawRect(Rect.fromLTWH(size.width / 2, size.height / 2, size.width / 2,
        size.height / 2), paint);

    // Draw crosshairs
    paint
      ..color = Colors.grey.withValues(alpha: 0.3)
      ..strokeWidth = 1;
    canvas.drawLine(
      Offset(size.width / 2, 0),
      Offset(size.width / 2, size.height),
      paint,
    );
    canvas.drawLine(
      Offset(0, size.height / 2),
      Offset(size.width, size.height / 2),
      paint,
    );

    // Draw mood position
    final x = ((mood.valence + 1) / 2) * size.width;
    final y = ((1 - mood.arousal) / 2) * size.height;

    paint
      ..color = Colors.white
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(x, y), 10, paint);

    paint
      ..color = Colors.black87
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawCircle(Offset(x, y), 10, paint);
  }

  @override
  bool shouldRepaint(covariant _MoodMapPainter oldDelegate) {
    return mood != oldDelegate.mood;
  }
}

class _PhotoCarousel extends StatelessWidget {
  final List<Photo> photos;

  const _PhotoCarousel({required this.photos});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 120,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: photos.length,
        itemBuilder: (context, index) {
          final photo = photos[index];
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: GestureDetector(
              onTap: () => _viewPhoto(context, photo, index),
              child: Container(
                width: 120,
                height: 120,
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
                  child: _PhotoImage(photo: photo),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  void _viewPhoto(BuildContext context, Photo photo, int index) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => _PhotoGalleryScreen(
          photos: photos,
          initialIndex: index,
        ),
      ),
    );
  }
}

/// Displays a photo thumbnail with loading and error states.
class _PhotoImage extends StatelessWidget {
  final Photo photo;

  const _PhotoImage({required this.photo});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final file = File(photo.thumbPath);

    return FutureBuilder<bool>(
      future: file.exists(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Container(
            color: theme.colorScheme.surfaceContainerHighest,
            child: const Center(
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          );
        }

        if (snapshot.data != true) {
          return Container(
            color: theme.colorScheme.surfaceContainerHighest,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.broken_image_outlined,
                  color: theme.colorScheme.outline,
                  size: 32,
                ),
                const SizedBox(height: 4),
                Text(
                  'Missing',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.outline,
                  ),
                ),
              ],
            ),
          );
        }

        return Image.file(
          file,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stack) => Container(
            color: theme.colorScheme.surfaceContainerHighest,
            child: Icon(
              Icons.broken_image_outlined,
              color: theme.colorScheme.outline,
            ),
          ),
        );
      },
    );
  }
}

/// Full-screen photo gallery with swipe navigation.
class _PhotoGalleryScreen extends StatefulWidget {
  final List<Photo> photos;
  final int initialIndex;

  const _PhotoGalleryScreen({
    required this.photos,
    required this.initialIndex,
  });

  @override
  State<_PhotoGalleryScreen> createState() => _PhotoGalleryScreenState();
}

class _PhotoGalleryScreenState extends State<_PhotoGalleryScreen> {
  late PageController _pageController;
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(
          '${_currentIndex + 1} of ${widget.photos.length}',
          style: const TextStyle(color: Colors.white),
        ),
      ),
      body: PageView.builder(
        controller: _pageController,
        itemCount: widget.photos.length,
        onPageChanged: (index) {
          setState(() => _currentIndex = index);
        },
        itemBuilder: (context, index) {
          final photo = widget.photos[index];
          return Center(
            child: InteractiveViewer(
              minScale: 0.5,
              maxScale: 4.0,
              child: Image.file(
                File(photo.path),
                fit: BoxFit.contain,
                errorBuilder: (context, error, stack) => Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.broken_image_outlined,
                      size: 64,
                      color: Colors.grey[600],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Failed to load image',
                      style: TextStyle(color: Colors.grey[600]),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Shows grouping information and provides manual override option.
class _GroupingInfo extends StatelessWidget {
  final Entry entry;

  const _GroupingInfo({required this.entry});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.auto_awesome,
                size: 20,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(width: 8),
              Text(
                'Grouping',
                style: theme.textTheme.titleSmall?.copyWith(
                  color: theme.colorScheme.primary,
                ),
              ),
              const Spacer(),
              if (entry.manualClusterOverride)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.secondaryContainer,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    'Manual',
                    style: TextStyle(
                      fontSize: 10,
                      color: theme.colorScheme.onSecondaryContainer,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _showWhyGrouped(context),
                  icon: const Icon(Icons.help_outline, size: 18),
                  label: const Text('Why grouped?'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _showMoveToCluster(context),
                  icon: const Icon(Icons.drive_file_move_outline, size: 18),
                  label: const Text('Move'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showWhyGrouped(BuildContext context) {
    Navigator.of(context).pop(); // Close entry drawer first
    WhyGroupedSheet.show(context, entry);
  }

  void _showMoveToCluster(BuildContext context) {
    // Show a dialog to move entry to a different cluster
    showDialog(
      context: context,
      builder: (context) => _MoveToClusterDialog(entry: entry),
    );
  }
}

/// Dialog for manually moving an entry to a different cluster.
class _MoveToClusterDialog extends ConsumerWidget {
  final Entry entry;

  const _MoveToClusterDialog({required this.entry});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return AlertDialog(
      title: const Text('Move to Cluster'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Moving this entry manually will prevent AI from automatically '
            'reassigning it.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          // In a full implementation, we would list available clusters
          // For now, show a placeholder
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.info_outline,
                  color: theme.colorScheme.outline,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Cluster management coming soon. For now, entries are '
                    'automatically grouped based on mood and themes.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        if (entry.manualClusterOverride)
          TextButton(
            onPressed: () async {
              final repository = ref.read(entryRepositoryProvider);
              await repository.setManualClusterOverride(entry.id, false);
              if (context.mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('AI will now manage this entry\'s grouping'),
                  ),
                );
              }
            },
            child: const Text('Let AI Decide'),
          ),
      ],
    );
  }
}
