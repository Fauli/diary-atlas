import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../atlas/placement_service.dart';
import '../../data/repositories/cluster_repository.dart';
import '../../data/repositories/entry_repository.dart';
import '../../data/services/photo_service.dart';
import '../../domain/entry.dart';
import '../../main.dart';
import '../atlas/atlas_screen.dart';
import '../constellation/constellation_screen.dart';
import '../settings/settings_screen.dart';
import 'entry_editor_screen.dart';
import 'search_screen.dart';

/// Provider for the entry repository.
/// Wired up to notify the backup service when data changes.
final entryRepositoryProvider = Provider<EntryRepository>((ref) {
  final db = ref.watch(databaseProvider);
  final backupService = ref.watch(backupServiceProvider);
  return EntryRepository(
    db,
    onDataChanged: () => backupService.recordChange(),
  );
});

/// Provider for the cluster repository.
final clusterRepositoryProvider = Provider<ClusterRepository>((ref) {
  final db = ref.watch(databaseProvider);
  return ClusterRepository(db);
});

/// Provider for the placement service.
final placementServiceProvider = Provider<PlacementService>((ref) {
  final entryRepo = ref.watch(entryRepositoryProvider);
  final clusterRepo = ref.watch(clusterRepositoryProvider);
  return PlacementService(
    entryRepository: entryRepo,
    clusterRepository: clusterRepo,
  );
});

/// Provider for the photo service.
final photoServiceProvider = Provider<PhotoService>((ref) {
  return PhotoService();
});

/// Provider for the list of entries.
final entriesProvider = StreamProvider<List<Entry>>((ref) {
  final repository = ref.watch(entryRepositoryProvider);
  return repository.watchAll();
});

/// Main diary screen showing list of entries.
class DiaryScreen extends ConsumerWidget {
  const DiaryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entriesAsync = ref.watch(entriesProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Memory Atlas'),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (context) => const SearchScreen(),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.map_outlined),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (context) => const AtlasScreen(),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.auto_awesome),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (context) => const ConstellationScreen(),
                ),
              );
            },
            tooltip: 'Year Constellation',
          ),
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (context) => const SettingsScreen(),
                ),
              );
            },
          ),
        ],
      ),
      body: entriesAsync.when(
        data: (entries) {
          if (entries.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.auto_stories_outlined,
                    size: 64,
                    color: Theme.of(context).colorScheme.outline,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Your diary is empty',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: Theme.of(context).colorScheme.outline,
                        ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Tap + to create your first entry',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Theme.of(context).colorScheme.outline,
                        ),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: entries.length,
            itemBuilder: (context, index) {
              final entry = entries[index];
              return _EntryCard(entry: entry);
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(
          child: Text('Error: $error'),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _createEntry(context),
        tooltip: 'New Entry',
        child: const Icon(Icons.add),
      ),
    );
  }

  void _createEntry(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => const EntryEditorScreen(),
      ),
    );
  }
}

class _EntryCard extends StatelessWidget {
  final Entry entry;

  const _EntryCard({required this.entry});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: InkWell(
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (context) => EntryEditorScreen(entry: entry),
            ),
          );
        },
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Photo thumbnail or mood indicator
              _buildLeadingIndicator(),
              const SizedBox(width: 12),
              // Content
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            entry.title ?? _formatDate(entry.occurredAt),
                            style: theme.textTheme.titleMedium,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (entry.isPersonal)
                          Padding(
                            padding: const EdgeInsets.only(right: 4),
                            child: Icon(
                              Icons.lock,
                              size: 14,
                              color: theme.colorScheme.outline,
                            ),
                          ),
                        if (entry.hasPhotos)
                          Icon(
                            Icons.photo_outlined,
                            size: 16,
                            color: theme.colorScheme.outline,
                          ),
                      ],
                    ),
                    if (entry.title != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        _formatDate(entry.occurredAt),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.outline,
                        ),
                      ),
                    ],
                    if (entry.body != null && entry.body!.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        entry.body!,
                        style: theme.textTheme.bodyMedium,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                    if (entry.tags.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 4,
                        runSpacing: 4,
                        children: entry.tags
                            .take(3)
                            .map((tag) => Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: theme.colorScheme.surfaceContainerHighest,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    tag,
                                    style: theme.textTheme.labelSmall,
                                  ),
                                ))
                            .toList(),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLeadingIndicator() {
    // Show photo thumbnail if entry has photos
    if (entry.hasPhotos && entry.photos.isNotEmpty) {
      final photo = entry.photos.first;
      final thumbPath = photo.thumbPath;

      return Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: _moodColor(entry.mood),
            width: 2,
          ),
        ),
        child: ClipOval(
          child: Image.file(
            File(thumbPath),
            width: 36,
            height: 36,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stack) => _buildMoodIndicator(),
          ),
        ),
      );
    }

    // Fall back to mood indicator
    return _buildMoodIndicator();
  }

  Widget _buildMoodIndicator() {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: _moodColor(entry.mood).withValues(alpha: 0.2),
        border: Border.all(
          color: _moodColor(entry.mood),
          width: 2,
        ),
      ),
      child: Center(
        child: Text(
          _moodEmoji(entry.mood),
          style: const TextStyle(fontSize: 18),
        ),
      ),
    );
  }

  Color _moodColor(Mood mood) {
    // Map valence to hue (red = negative, green = positive)
    // Map arousal to saturation
    final hue = (mood.valence + 1) * 60; // 0 (red) to 120 (green)
    final saturation = 0.5 + (mood.arousal + 1) * 0.25; // 0.5 to 1.0
    return HSLColor.fromAHSL(1, hue, saturation, 0.5).toColor();
  }

  String _moodEmoji(Mood mood) {
    // Simple emoji based on valence/arousal quadrant
    if (mood.valence >= 0 && mood.arousal >= 0) return '😊'; // Happy/Excited
    if (mood.valence >= 0 && mood.arousal < 0) return '😌'; // Calm/Content
    if (mood.valence < 0 && mood.arousal >= 0) return '😤'; // Angry/Anxious
    return '😔'; // Sad/Tired
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);

    if (diff.inDays == 0) {
      return 'Today';
    } else if (diff.inDays == 1) {
      return 'Yesterday';
    } else if (diff.inDays < 7) {
      return '${diff.inDays} days ago';
    } else {
      return '${date.day}/${date.month}/${date.year}';
    }
  }
}
