import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../domain/entry.dart';
import '../../domain/filter.dart';
import 'diary_screen.dart';
import 'entry_editor_screen.dart';
import 'calendar_view.dart';
import 'search_screen.dart';
import 'filter_sheet.dart';
import '../atlas/atlas_screen.dart';
import '../settings/settings_screen.dart';

/// Provider for the current filter criteria.
final filterProvider = StateProvider<FilterCriteria>((ref) => FilterCriteria.none);

/// Provider for filtered entries.
/// Watches the entries stream to rebuild when entries change.
final filteredEntriesProvider = FutureProvider<List<Entry>>((ref) async {
  // Watch the entries stream to trigger refresh when entries change
  ref.watch(entriesProvider);

  final filter = ref.watch(filterProvider);
  final repository = ref.watch(entryRepositoryProvider);

  if (!filter.hasFilters) {
    return repository.getAll();
  }
  return repository.getFiltered(filter);
});

/// Provider for view mode (list or calendar).
final viewModeProvider = StateProvider<ViewMode>((ref) => ViewMode.list);

enum ViewMode { list, calendar }

/// Main timeline screen with date-grouped entries.
class TimelineScreen extends ConsumerWidget {
  const TimelineScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final viewMode = ref.watch(viewModeProvider);
    final filter = ref.watch(filterProvider);
    final entriesAsync = ref.watch(filteredEntriesProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Memory Atlas'),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () => _openSearch(context),
          ),
          IconButton(
            icon: const Icon(Icons.filter_list),
            onPressed: () => showFilterSheet(context, ref),
            tooltip: 'Filters',
          ),
          IconButton(
            icon: Icon(
              viewMode == ViewMode.list
                  ? Icons.calendar_month_outlined
                  : Icons.list,
            ),
            onPressed: () {
              ref.read(viewModeProvider.notifier).state =
                  viewMode == ViewMode.list ? ViewMode.calendar : ViewMode.list;
            },
            tooltip: viewMode == ViewMode.list ? 'Calendar view' : 'List view',
          ),
          IconButton(
            icon: const Icon(Icons.map_outlined),
            onPressed: () => _openAtlas(context),
          ),
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => _openSettings(context),
          ),
        ],
      ),
      body: Column(
        children: [
          // Filter chips
          if (filter.hasFilters) _FilterChips(filter: filter),

          // Content
          Expanded(
            child: entriesAsync.when(
              data: (entries) {
                if (entries.isEmpty) {
                  return _EmptyState(hasFilters: filter.hasFilters);
                }

                if (viewMode == ViewMode.calendar) {
                  return CalendarView(entries: entries);
                }

                return _TimelineList(entries: entries);
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, stack) => Center(child: Text('Error: $error')),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _createEntry(context),
        tooltip: 'New Entry',
        child: const Icon(Icons.add),
      ),
    );
  }

  void _openSearch(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (context) => const SearchScreen()),
    );
  }

  void _openAtlas(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (context) => const AtlasScreen()),
    );
  }

  void _openSettings(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (context) => const SettingsScreen()),
    );
  }

  void _createEntry(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (context) => const EntryEditorScreen()),
    );
  }
}

class _FilterChips extends ConsumerWidget {
  final FilterCriteria filter;

  const _FilterChips({required this.filter});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
        border: Border(
          bottom: BorderSide(color: theme.colorScheme.outline.withValues(alpha: 0.2)),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  if (filter.searchQuery != null)
                    _Chip(
                      label: 'Search: ${filter.searchQuery}',
                      onRemove: () => ref.read(filterProvider.notifier).state =
                          filter.clearSearch(),
                    ),
                  if (filter.dateRange != null)
                    _Chip(
                      label: _formatDateRange(filter.dateRange!),
                      onRemove: () => ref.read(filterProvider.notifier).state =
                          filter.clearDateRange(),
                    ),
                  if (filter.moodArea != null)
                    _Chip(
                      label: _formatMoodArea(filter.moodArea!),
                      onRemove: () => ref.read(filterProvider.notifier).state =
                          filter.clearMoodArea(),
                    ),
                  for (final tag in filter.tags)
                    _Chip(
                      label: '#$tag',
                      onRemove: () => ref.read(filterProvider.notifier).state =
                          filter.copyWith(
                        tags: filter.tags.where((t) => t != tag).toList(),
                      ),
                    ),
                ],
              ),
            ),
          ),
          TextButton(
            onPressed: () =>
                ref.read(filterProvider.notifier).state = FilterCriteria.none,
            child: const Text('Clear'),
          ),
        ],
      ),
    );
  }

  String _formatDateRange(DateRange range) {
    final formatter = DateFormat('MMM d');
    return '${formatter.format(range.start)} - ${formatter.format(range.end)}';
  }

  String _formatMoodArea(MoodArea area) {
    if (area == MoodArea.happy) return 'Happy';
    if (area == MoodArea.calm) return 'Calm';
    if (area == MoodArea.anxious) return 'Anxious';
    if (area == MoodArea.sad) return 'Sad';
    return 'Custom mood';
  }
}

class _Chip extends StatelessWidget {
  final String label;
  final VoidCallback onRemove;

  const _Chip({required this.label, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: InputChip(
        label: Text(label),
        onDeleted: onRemove,
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final bool hasFilters;

  const _EmptyState({required this.hasFilters});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            hasFilters ? Icons.filter_list_off : Icons.auto_stories_outlined,
            size: 64,
            color: theme.colorScheme.outline,
          ),
          const SizedBox(height: 16),
          Text(
            hasFilters ? 'No matching entries' : 'Your diary is empty',
            style: theme.textTheme.titleMedium?.copyWith(
              color: theme.colorScheme.outline,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            hasFilters
                ? 'Try adjusting your filters'
                : 'Tap + to create your first entry',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.outline,
            ),
          ),
        ],
      ),
    );
  }
}

class _TimelineList extends StatelessWidget {
  final List<Entry> entries;

  const _TimelineList({required this.entries});

  @override
  Widget build(BuildContext context) {
    // Group entries by date
    final grouped = _groupByDate(entries);
    final dates = grouped.keys.toList()..sort((a, b) => b.compareTo(a));

    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 80),
      itemCount: dates.length,
      itemBuilder: (context, index) {
        final date = dates[index];
        final dayEntries = grouped[date]!;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _DateHeader(date: date),
            ...dayEntries.map((entry) => _EntryCard(entry: entry)),
          ],
        );
      },
    );
  }

  Map<DateTime, List<Entry>> _groupByDate(List<Entry> entries) {
    final grouped = <DateTime, List<Entry>>{};
    for (final entry in entries) {
      final date = DateTime(
        entry.occurredAt.year,
        entry.occurredAt.month,
        entry.occurredAt.day,
      );
      grouped.putIfAbsent(date, () => []).add(entry);
    }
    return grouped;
  }
}

class _DateHeader extends StatelessWidget {
  final DateTime date;

  const _DateHeader({required this.date});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Text(
        _formatDate(date),
        style: theme.textTheme.titleSmall?.copyWith(
          color: theme.colorScheme.primary,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));

    if (date == today) {
      return 'Today';
    } else if (date == yesterday) {
      return 'Yesterday';
    } else if (date.year == now.year) {
      return DateFormat('EEEE, MMMM d').format(date);
    } else {
      return DateFormat('EEEE, MMMM d, yyyy').format(date);
    }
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
              // Mood indicator
              Container(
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
              ),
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
                            entry.title ?? DateFormat('h:mm a').format(entry.occurredAt),
                            style: theme.textTheme.titleMedium,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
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
                        DateFormat('h:mm a').format(entry.occurredAt),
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

  Color _moodColor(Mood mood) {
    final hue = (mood.valence + 1) * 60;
    final saturation = 0.5 + (mood.arousal + 1) * 0.25;
    return HSLColor.fromAHSL(1, hue, saturation, 0.5).toColor();
  }

  String _moodEmoji(Mood mood) {
    if (mood.valence >= 0 && mood.arousal >= 0) return '😊';
    if (mood.valence >= 0 && mood.arousal < 0) return '😌';
    if (mood.valence < 0 && mood.arousal >= 0) return '😤';
    return '😔';
  }
}
