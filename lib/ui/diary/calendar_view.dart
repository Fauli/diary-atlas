import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../domain/entry.dart';
import '../../domain/filter.dart';
import 'timeline_screen.dart';
import 'entry_editor_screen.dart';

/// Provider for the currently displayed month.
final selectedMonthProvider = StateProvider<DateTime>((ref) {
  final now = DateTime.now();
  return DateTime(now.year, now.month, 1);
});

/// Calendar view showing entries by month.
class CalendarView extends ConsumerWidget {
  final List<Entry> entries;

  const CalendarView({super.key, required this.entries});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedMonth = ref.watch(selectedMonthProvider);
    final theme = Theme.of(context);

    // Group entries by day for the selected month
    final entriesByDay = _groupByDay(entries, selectedMonth);

    return Column(
      children: [
        // Month navigation
        _MonthNavigator(
          selectedMonth: selectedMonth,
          onPreviousMonth: () {
            ref.read(selectedMonthProvider.notifier).state = DateTime(
              selectedMonth.year,
              selectedMonth.month - 1,
              1,
            );
          },
          onNextMonth: () {
            ref.read(selectedMonthProvider.notifier).state = DateTime(
              selectedMonth.year,
              selectedMonth.month + 1,
              1,
            );
          },
        ),

        // Day of week headers
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun']
                .map((day) => Expanded(
                      child: Center(
                        child: Text(
                          day,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.outline,
                          ),
                        ),
                      ),
                    ))
                .toList(),
          ),
        ),
        const SizedBox(height: 8),

        // Calendar grid
        Expanded(
          child: _CalendarGrid(
            selectedMonth: selectedMonth,
            entriesByDay: entriesByDay,
          ),
        ),
      ],
    );
  }

  Map<int, List<Entry>> _groupByDay(List<Entry> entries, DateTime month) {
    final result = <int, List<Entry>>{};
    for (final entry in entries) {
      if (entry.occurredAt.year == month.year &&
          entry.occurredAt.month == month.month) {
        final day = entry.occurredAt.day;
        result.putIfAbsent(day, () => []).add(entry);
      }
    }
    return result;
  }
}

class _MonthNavigator extends StatelessWidget {
  final DateTime selectedMonth;
  final VoidCallback onPreviousMonth;
  final VoidCallback onNextMonth;

  const _MonthNavigator({
    required this.selectedMonth,
    required this.onPreviousMonth,
    required this.onNextMonth,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.all(8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            icon: const Icon(Icons.chevron_left),
            onPressed: onPreviousMonth,
          ),
          Text(
            DateFormat('MMMM yyyy').format(selectedMonth),
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          IconButton(
            icon: const Icon(Icons.chevron_right),
            onPressed: onNextMonth,
          ),
        ],
      ),
    );
  }
}

class _CalendarGrid extends ConsumerWidget {
  final DateTime selectedMonth;
  final Map<int, List<Entry>> entriesByDay;

  const _CalendarGrid({
    required this.selectedMonth,
    required this.entriesByDay,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final daysInMonth = DateTime(
      selectedMonth.year,
      selectedMonth.month + 1,
      0,
    ).day;

    // First day of month (1 = Monday, 7 = Sunday)
    final firstWeekday = DateTime(
      selectedMonth.year,
      selectedMonth.month,
      1,
    ).weekday;

    // Calculate number of rows needed
    final totalCells = firstWeekday - 1 + daysInMonth;
    final rows = (totalCells / 7).ceil();

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: rows,
      itemBuilder: (context, rowIndex) {
        return Row(
          children: List.generate(7, (colIndex) {
            final cellIndex = rowIndex * 7 + colIndex;
            final dayNumber = cellIndex - (firstWeekday - 2);

            if (dayNumber < 1 || dayNumber > daysInMonth) {
              return const Expanded(child: SizedBox(height: 80));
            }

            final dayEntries = entriesByDay[dayNumber] ?? [];

            return Expanded(
              child: _DayCell(
                day: dayNumber,
                entries: dayEntries,
                isToday: _isToday(dayNumber),
                onTap: () => _showDayEntries(context, ref, dayNumber, dayEntries),
              ),
            );
          }),
        );
      },
    );
  }

  bool _isToday(int day) {
    final now = DateTime.now();
    return selectedMonth.year == now.year &&
        selectedMonth.month == now.month &&
        day == now.day;
  }

  void _showDayEntries(
    BuildContext context,
    WidgetRef ref,
    int day,
    List<Entry> entries,
  ) {
    if (entries.isEmpty) {
      // Create new entry for this day
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (context) => const EntryEditorScreen(),
        ),
      );
    } else if (entries.length == 1) {
      // Open single entry
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (context) => EntryEditorScreen(entry: entries.first),
        ),
      );
    } else {
      // Filter to this day's entries
      final date = DateTime(selectedMonth.year, selectedMonth.month, day);
      ref.read(filterProvider.notifier).state = FilterCriteria(
        dateRange: DateRange(
          start: date,
          end: date.add(const Duration(days: 1)),
        ),
      );
      ref.read(viewModeProvider.notifier).state = ViewMode.list;
    }
  }
}

class _DayCell extends StatelessWidget {
  final int day;
  final List<Entry> entries;
  final bool isToday;
  final VoidCallback onTap;

  const _DayCell({
    required this.day,
    required this.entries,
    required this.isToday,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasEntries = entries.isNotEmpty;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 80,
        margin: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: isToday
              ? theme.colorScheme.primaryContainer.withValues(alpha: 0.3)
              : null,
          borderRadius: BorderRadius.circular(8),
          border: isToday
              ? Border.all(color: theme.colorScheme.primary, width: 2)
              : Border.all(color: theme.colorScheme.outline.withValues(alpha: 0.2)),
        ),
        child: Column(
          children: [
            // Day number
            Padding(
              padding: const EdgeInsets.all(4),
              child: Text(
                '$day',
                style: theme.textTheme.bodySmall?.copyWith(
                  fontWeight: isToday ? FontWeight.bold : null,
                  color: isToday ? theme.colorScheme.primary : null,
                ),
              ),
            ),

            // Entry indicators
            if (hasEntries)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: _EntryIndicators(entries: entries),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _EntryIndicators extends StatelessWidget {
  final List<Entry> entries;

  const _EntryIndicators({required this.entries});

  @override
  Widget build(BuildContext context) {
    // Show mood dots for entries (up to 4)
    final displayEntries = entries.take(4).toList();
    final hasMore = entries.length > 4;

    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 2,
      runSpacing: 2,
      children: [
        ...displayEntries.map((entry) => _MoodDot(mood: entry.mood)),
        if (hasMore)
          Text(
            '+${entries.length - 4}',
            style: Theme.of(context).textTheme.labelSmall,
          ),
      ],
    );
  }
}

class _MoodDot extends StatelessWidget {
  final Mood mood;

  const _MoodDot({required this.mood});

  @override
  Widget build(BuildContext context) {
    final hue = (mood.valence + 1) * 60;
    final saturation = 0.5 + (mood.arousal + 1) * 0.25;
    final color = HSLColor.fromAHSL(1, hue, saturation, 0.5).toColor();

    return Container(
      width: 10,
      height: 10,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color,
      ),
    );
  }
}
