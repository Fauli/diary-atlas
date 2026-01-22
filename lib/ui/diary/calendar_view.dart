import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../atlas/palettes.dart';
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
/// Beautiful, mood-aware calendar with subtle visual indicators.
class CalendarView extends ConsumerWidget {
  final List<Entry> entries;

  const CalendarView({super.key, required this.entries});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedMonth = ref.watch(selectedMonthProvider);
    final theme = Theme.of(context);

    // Group entries by day for the selected month
    final entriesByDay = _groupByDay(entries, selectedMonth);

    // Calculate month statistics for visual display
    final monthEntryCount = entriesByDay.values.fold<int>(0, (sum, list) => sum + list.length);

    return Column(
      children: [
        // Month navigation with entry count
        _MonthNavigator(
          selectedMonth: selectedMonth,
          entryCount: monthEntryCount,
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
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: theme.colorScheme.outline.withValues(alpha: 0.1),
              ),
            ),
          ),
          child: Row(
            children: ['M', 'T', 'W', 'T', 'F', 'S', 'S']
                .asMap()
                .entries
                .map((entry) => Expanded(
                      child: Center(
                        child: Text(
                          entry.value,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: entry.key >= 5
                                ? theme.colorScheme.outline.withValues(alpha: 0.5)
                                : theme.colorScheme.outline,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ))
                .toList(),
          ),
        ),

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
  final int entryCount;
  final VoidCallback onPreviousMonth;
  final VoidCallback onNextMonth;

  const _MonthNavigator({
    required this.selectedMonth,
    required this.entryCount,
    required this.onPreviousMonth,
    required this.onNextMonth,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      child: Row(
        children: [
          // Previous month button
          _NavButton(
            icon: Icons.chevron_left_rounded,
            onPressed: onPreviousMonth,
          ),

          // Month and year with entry count
          Expanded(
            child: Column(
              children: [
                Text(
                  DateFormat('MMMM').format(selectedMonth),
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      DateFormat('yyyy').format(selectedMonth),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.outline,
                      ),
                    ),
                    if (entryCount > 0) ...[
                      Container(
                        margin: const EdgeInsets.symmetric(horizontal: 8),
                        width: 3,
                        height: 3,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: theme.colorScheme.outline.withValues(alpha: 0.5),
                        ),
                      ),
                      Text(
                        '$entryCount ${entryCount == 1 ? 'memory' : 'memories'}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.primary.withValues(alpha: 0.8),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),

          // Next month button
          _NavButton(
            icon: Icons.chevron_right_rounded,
            onPressed: onNextMonth,
          ),
        ],
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onPressed;

  const _NavButton({required this.icon, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: theme.colorScheme.outline.withValues(alpha: 0.15),
            ),
          ),
          child: Icon(
            icon,
            size: 24,
            color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
          ),
        ),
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

    // Calculate average mood color for background tint
    Color? backgroundTint;
    if (hasEntries) {
      double avgValence = 0;
      double avgArousal = 0;
      for (final entry in entries) {
        avgValence += entry.mood.valence;
        avgArousal += entry.mood.arousal;
      }
      avgValence /= entries.length;
      avgArousal /= entries.length;
      backgroundTint = MoodColors.backgroundForMood(avgValence, avgArousal, opacity: 0.12);
    }

    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 72,
        margin: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: isToday
              ? theme.colorScheme.primaryContainer.withValues(alpha: 0.25)
              : backgroundTint,
          borderRadius: BorderRadius.circular(10),
          border: isToday
              ? Border.all(color: theme.colorScheme.primary.withValues(alpha: 0.6), width: 1.5)
              : hasEntries
                  ? null
                  : Border.all(color: theme.colorScheme.outline.withValues(alpha: 0.08)),
          boxShadow: hasEntries
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.03),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Column(
          children: [
            // Day number
            Padding(
              padding: const EdgeInsets.only(top: 6, bottom: 4),
              child: Container(
                width: 24,
                height: 24,
                decoration: isToday
                    ? BoxDecoration(
                        shape: BoxShape.circle,
                        color: theme.colorScheme.primary,
                      )
                    : null,
                alignment: Alignment.center,
                child: Text(
                  '$day',
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight: isToday || hasEntries ? FontWeight.w600 : FontWeight.w400,
                    color: isToday
                        ? theme.colorScheme.onPrimary
                        : hasEntries
                            ? theme.colorScheme.onSurface
                            : theme.colorScheme.onSurface.withValues(alpha: 0.5),
                    fontSize: 12,
                  ),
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
    final theme = Theme.of(context);

    // For single entry, show emoji
    if (entries.length == 1) {
      return Center(
        child: Text(
          _getMoodEmoji(entries.first.mood),
          style: const TextStyle(fontSize: 18),
        ),
      );
    }

    // For multiple entries, show mood dots (up to 5)
    final displayEntries = entries.take(5).toList();
    final hasMore = entries.length > 5;

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 3,
          runSpacing: 3,
          children: displayEntries.map((entry) => _MoodDot(mood: entry.mood)).toList(),
        ),
        if (hasMore) ...[
          const SizedBox(height: 2),
          Text(
            '+${entries.length - 5}',
            style: theme.textTheme.labelSmall?.copyWith(
              fontSize: 9,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }

  String _getMoodEmoji(Mood mood) {
    if (mood.valence >= 0.3 && mood.arousal >= 0.3) return '😊';
    if (mood.valence >= 0.3 && mood.arousal < -0.3) return '😌';
    if (mood.valence < -0.3 && mood.arousal >= 0.3) return '😤';
    if (mood.valence < -0.3 && mood.arousal < -0.3) return '😔';
    if (mood.valence >= 0.3) return '🙂';
    if (mood.valence < -0.3) return '😕';
    return '😐';
  }
}

class _MoodDot extends StatelessWidget {
  final Mood mood;

  const _MoodDot({required this.mood});

  @override
  Widget build(BuildContext context) {
    // Use the palette system for consistent colors
    final color = MoodColors.forMood(mood.valence, mood.arousal);

    return Container(
      width: 8,
      height: 8,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color,
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.4),
            blurRadius: 2,
            spreadRadius: 0.5,
          ),
        ],
      ),
    );
  }
}
