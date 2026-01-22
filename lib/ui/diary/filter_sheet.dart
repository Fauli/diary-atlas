import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/filter.dart';
import 'diary_screen.dart';
import 'timeline_screen.dart';

/// Provider for all available tags.
final allTagsProvider = FutureProvider<List<String>>((ref) async {
  final repository = ref.watch(entryRepositoryProvider);
  return repository.getAllTags();
});

/// Shows a bottom sheet for filtering entries.
Future<void> showFilterSheet(BuildContext context, WidgetRef ref) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => const _FilterSheet(),
  );
}

class _FilterSheet extends ConsumerStatefulWidget {
  const _FilterSheet();

  @override
  ConsumerState<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends ConsumerState<_FilterSheet> {
  late FilterCriteria _filter;
  DateRange? _dateRange;
  MoodArea? _moodArea;
  Set<String> _selectedTags = {};

  @override
  void initState() {
    super.initState();
    _filter = ref.read(filterProvider);
    _dateRange = _filter.dateRange;
    _moodArea = _filter.moodArea;
    _selectedTags = _filter.tags.toSet();
  }

  void _apply() {
    ref.read(filterProvider.notifier).state = FilterCriteria(
      searchQuery: _filter.searchQuery,
      dateRange: _dateRange,
      moodArea: _moodArea,
      tags: _selectedTags.toList(),
    );
    Navigator.of(context).pop();
  }

  void _clear() {
    setState(() {
      _dateRange = null;
      _moodArea = null;
      _selectedTags = {};
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tagsAsync = ref.watch(allTagsProvider);

    return DraggableScrollableSheet(
      initialChildSize: 0.7,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollController) {
        return Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Filters',
                    style: theme.textTheme.titleLarge,
                  ),
                  Row(
                    children: [
                      TextButton(
                        onPressed: _clear,
                        child: const Text('Clear'),
                      ),
                      FilledButton(
                        onPressed: _apply,
                        child: const Text('Apply'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Divider(),

            // Content
            Expanded(
              child: ListView(
                controller: scrollController,
                padding: const EdgeInsets.all(16),
                children: [
                  // Date Range
                  _SectionTitle(title: 'Date Range'),
                  _DateRangePicker(
                    selected: _dateRange,
                    onChanged: (range) => setState(() => _dateRange = range),
                  ),
                  const SizedBox(height: 24),

                  // Mood Area
                  _SectionTitle(title: 'Mood'),
                  _MoodAreaPicker(
                    selected: _moodArea,
                    onChanged: (area) => setState(() => _moodArea = area),
                  ),
                  const SizedBox(height: 24),

                  // Tags
                  _SectionTitle(title: 'Tags'),
                  tagsAsync.when(
                    data: (tags) => _TagPicker(
                      allTags: tags,
                      selectedTags: _selectedTags,
                      onChanged: (selected) =>
                          setState(() => _selectedTags = selected),
                    ),
                    loading: () => const Center(
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: CircularProgressIndicator(),
                      ),
                    ),
                    error: (error, stack) => Text('Error: $error'),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;

  const _SectionTitle({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
      ),
    );
  }
}

class _DateRangePicker extends StatelessWidget {
  final DateRange? selected;
  final ValueChanged<DateRange?> onChanged;

  const _DateRangePicker({required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _DateRangeChip(
          label: 'Today',
          isSelected: _isToday(selected),
          onTap: () => onChanged(DateRange.today()),
        ),
        _DateRangeChip(
          label: 'This Week',
          isSelected: _isThisWeek(selected),
          onTap: () => onChanged(DateRange.thisWeek()),
        ),
        _DateRangeChip(
          label: 'This Month',
          isSelected: _isThisMonth(selected),
          onTap: () => onChanged(DateRange.thisMonth()),
        ),
        _DateRangeChip(
          label: 'Custom...',
          isSelected: selected != null &&
              !_isToday(selected) &&
              !_isThisWeek(selected) &&
              !_isThisMonth(selected),
          onTap: () => _showCustomDatePicker(context),
        ),
        if (selected != null)
          _DateRangeChip(
            label: 'Clear',
            isSelected: false,
            onTap: () => onChanged(null),
          ),
      ],
    );
  }

  bool _isToday(DateRange? range) {
    if (range == null) return false;
    final today = DateRange.today();
    return range.start == today.start && range.end == today.end;
  }

  bool _isThisWeek(DateRange? range) {
    if (range == null) return false;
    final thisWeek = DateRange.thisWeek();
    return range.start == thisWeek.start && range.end == thisWeek.end;
  }

  bool _isThisMonth(DateRange? range) {
    if (range == null) return false;
    final thisMonth = DateRange.thisMonth();
    return range.start == thisMonth.start && range.end == thisMonth.end;
  }

  Future<void> _showCustomDatePicker(BuildContext context) async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: now.add(const Duration(days: 1)),
      initialDateRange: selected != null
          ? DateTimeRange(start: selected!.start, end: selected!.end)
          : null,
    );

    if (picked != null) {
      onChanged(DateRange(start: picked.start, end: picked.end));
    }
  }
}

class _DateRangeChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _DateRangeChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (_) => onTap(),
    );
  }
}

class _MoodAreaPicker extends StatelessWidget {
  final MoodArea? selected;
  final ValueChanged<MoodArea?> onChanged;

  const _MoodAreaPicker({required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // 2x2 grid for mood quadrants
        Row(
          children: [
            Expanded(
              child: _MoodQuadrant(
                label: 'Anxious',
                emoji: '😤',
                area: MoodArea.anxious,
                isSelected: selected == MoodArea.anxious,
                onTap: () => onChanged(
                  selected == MoodArea.anxious ? null : MoodArea.anxious,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _MoodQuadrant(
                label: 'Happy',
                emoji: '😊',
                area: MoodArea.happy,
                isSelected: selected == MoodArea.happy,
                onTap: () => onChanged(
                  selected == MoodArea.happy ? null : MoodArea.happy,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _MoodQuadrant(
                label: 'Sad',
                emoji: '😔',
                area: MoodArea.sad,
                isSelected: selected == MoodArea.sad,
                onTap: () => onChanged(
                  selected == MoodArea.sad ? null : MoodArea.sad,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _MoodQuadrant(
                label: 'Calm',
                emoji: '😌',
                area: MoodArea.calm,
                isSelected: selected == MoodArea.calm,
                onTap: () => onChanged(
                  selected == MoodArea.calm ? null : MoodArea.calm,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _MoodQuadrant extends StatelessWidget {
  final String label;
  final String emoji;
  final MoodArea area;
  final bool isSelected;
  final VoidCallback onTap;

  const _MoodQuadrant({
    required this.label,
    required this.emoji,
    required this.area,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected
              ? theme.colorScheme.primaryContainer
              : theme.colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(12),
          border: isSelected
              ? Border.all(color: theme.colorScheme.primary, width: 2)
              : null,
        ),
        child: Column(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 24)),
            const SizedBox(height: 4),
            Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: isSelected ? FontWeight.bold : null,
                color: isSelected ? theme.colorScheme.onPrimaryContainer : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TagPicker extends StatelessWidget {
  final List<String> allTags;
  final Set<String> selectedTags;
  final ValueChanged<Set<String>> onChanged;

  const _TagPicker({
    required this.allTags,
    required this.selectedTags,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    if (allTags.isEmpty) {
      return Text(
        'No tags yet. Add tags to your entries to filter by them.',
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.outline,
            ),
      );
    }

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: allTags.map((tag) {
        final isSelected = selectedTags.contains(tag);
        return FilterChip(
          label: Text(tag),
          selected: isSelected,
          onSelected: (selected) {
            final newSet = Set<String>.from(selectedTags);
            if (selected) {
              newSet.add(tag);
            } else {
              newSet.remove(tag);
            }
            onChanged(newSet);
          },
        );
      }).toList(),
    );
  }
}
