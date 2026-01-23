import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../constellation/constellation_state.dart';

/// Year selector bar shown at the bottom of the constellation screen.
///
/// Allows navigation between years with entry counts.
class YearSelector extends ConsumerWidget {
  const YearSelector({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final availableYears = ref.watch(availableYearsProvider);
    final selectedYear = ref.watch(constellationYearProvider);

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.transparent,
            const Color(0xFF0D1B2A).withValues(alpha: 0.8),
            const Color(0xFF0D1B2A),
          ],
          stops: const [0.0, 0.4, 1.0],
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: availableYears.when(
            data: (years) => _YearSelectorRow(
              years: years,
              selectedYear: selectedYear,
              onYearSelected: (year) {
                ref.read(constellationYearProvider.notifier).state = year;
                ref.read(constellationStateProvider.notifier).initialize(year);
              },
            ),
            loading: () => const SizedBox(
              height: 48,
              child: Center(
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white54,
                  ),
                ),
              ),
            ),
            error: (error, stackTrace) => const SizedBox(height: 48),
          ),
        ),
      ),
    );
  }
}

class _YearSelectorRow extends StatelessWidget {
  final List<int> years;
  final int selectedYear;
  final ValueChanged<int> onYearSelected;

  const _YearSelectorRow({
    required this.years,
    required this.selectedYear,
    required this.onYearSelected,
  });

  @override
  Widget build(BuildContext context) {
    // Find index of selected year (or use last if not found)
    final selectedIndex = years.indexOf(selectedYear);
    final canGoPrevious = selectedIndex > 0;
    final canGoNext = selectedIndex < years.length - 1;

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        // Previous year button
        IconButton(
          onPressed: canGoPrevious
              ? () => onYearSelected(years[selectedIndex - 1])
              : null,
          icon: Icon(
            Icons.chevron_left,
            color: canGoPrevious
                ? Colors.white.withValues(alpha: 0.8)
                : Colors.white.withValues(alpha: 0.2),
          ),
          tooltip: canGoPrevious ? '${years[selectedIndex - 1]}' : null,
        ),

        // Year chips
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: years.map((year) {
                final isSelected = year == selectedYear;
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: _YearChip(
                    year: year,
                    isSelected: isSelected,
                    onTap: () => onYearSelected(year),
                  ),
                );
              }).toList(),
            ),
          ),
        ),

        // Next year button
        IconButton(
          onPressed:
              canGoNext ? () => onYearSelected(years[selectedIndex + 1]) : null,
          icon: Icon(
            Icons.chevron_right,
            color: canGoNext
                ? Colors.white.withValues(alpha: 0.8)
                : Colors.white.withValues(alpha: 0.2),
          ),
          tooltip: canGoNext ? '${years[selectedIndex + 1]}' : null,
        ),
      ],
    );
  }
}

class _YearChip extends StatelessWidget {
  final int year;
  final bool isSelected;
  final VoidCallback onTap;

  const _YearChip({
    required this.year,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? Colors.white.withValues(alpha: 0.2)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected
                ? Colors.white.withValues(alpha: 0.4)
                : Colors.white.withValues(alpha: 0.1),
            width: 1,
          ),
        ),
        child: Text(
          '$year',
          style: TextStyle(
            fontFamily: 'DM Sans',
            fontSize: 14,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
            color: isSelected
                ? Colors.white
                : Colors.white.withValues(alpha: 0.6),
          ),
        ),
      ),
    );
  }
}

/// Compact year selector for mobile showing just arrows and current year.
class CompactYearSelector extends ConsumerWidget {
  const CompactYearSelector({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final availableYears = ref.watch(availableYearsProvider);
    final selectedYear = ref.watch(constellationYearProvider);

    return availableYears.when(
      data: (years) {
        final selectedIndex = years.indexOf(selectedYear);
        final canGoPrevious = selectedIndex > 0;
        final canGoNext = selectedIndex < years.length - 1;

        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              onPressed: canGoPrevious
                  ? () {
                      final newYear = years[selectedIndex - 1];
                      ref.read(constellationYearProvider.notifier).state = newYear;
                      ref.read(constellationStateProvider.notifier).initialize(newYear);
                    }
                  : null,
              icon: const Icon(Icons.chevron_left),
              iconSize: 20,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
            ),
            Text(
              '$selectedYear',
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 16,
              ),
            ),
            IconButton(
              onPressed: canGoNext
                  ? () {
                      final newYear = years[selectedIndex + 1];
                      ref.read(constellationYearProvider.notifier).state = newYear;
                      ref.read(constellationStateProvider.notifier).initialize(newYear);
                    }
                  : null,
              icon: const Icon(Icons.chevron_right),
              iconSize: 20,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
            ),
          ],
        );
      },
      loading: () => Text('$selectedYear'),
      error: (error, stackTrace) => Text('$selectedYear'),
    );
  }
}
