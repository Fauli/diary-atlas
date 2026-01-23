import 'dart:math' as math;

import 'package:flutter/painting.dart';

import '../atlas/palettes.dart';
import '../domain/entry.dart';
import 'constellation_state.dart';

/// Layout calculator for the constellation spiral.
///
/// Entries are positioned along a spiral galaxy pattern where:
/// - Center = January 1st
/// - Outer edge = December 31st
/// - ~2.5 rotations through the year
class ConstellationLayout {
  ConstellationLayout._();

  /// Minimum radius of the spiral (center).
  static const double minRadius = 80;

  /// Maximum radius of the spiral (outer edge).
  static const double maxRadius = 450;

  /// Number of rotations through the year.
  static const double spiralRotations = 2.5;

  /// Base star size.
  static const double baseStarSize = 8;

  /// Maximum gap in days before breaking the constellation line.
  static const int maxGapDays = 7;

  /// Month labels.
  static const List<String> monthLabels = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  /// Lays out stars along the spiral for the given entries and year.
  static List<ConstellationStar> layoutStars(List<Entry> entries, int year) {
    final yearStart = DateTime(year, 1, 1);
    final yearEnd = DateTime(year + 1, 1, 1);
    final daysInYear = yearEnd.difference(yearStart).inDays;

    // Sort entries by date
    final sortedEntries = entries.toList()
      ..sort((a, b) => a.occurredAt.compareTo(b.occurredAt));

    return sortedEntries.map((entry) {
      final dayOfYear = entry.occurredAt.difference(yearStart).inDays;
      final progress = dayOfYear / daysInYear;

      // Calculate spiral position
      final angle = progress * spiralRotations * 2 * math.pi - math.pi / 2;
      final radius = minRadius + (maxRadius - minRadius) * progress;
      final position = Offset(
        math.cos(angle) * radius,
        math.sin(angle) * radius,
      );

      // Get mood color
      final color = MoodColors.forMood(entry.mood.valence, entry.mood.arousal);

      // Calculate size based on content
      final size = _calculateSize(entry);

      // Generate stable twinkle phase from entry ID
      final twinklePhase = _hashToPhase(entry.id);

      return ConstellationStar(
        entryId: entry.id,
        position: position,
        color: color,
        size: size,
        hasPhotos: entry.hasPhotos,
        title: entry.title,
        twinklePhase: twinklePhase,
        occurredAt: entry.occurredAt,
      );
    }).toList();
  }

  /// Computes month markers positioned along the spiral.
  static List<MonthMarker> computeMonthMarkers(int year, List<Entry> entries) {
    final yearStart = DateTime(year, 1, 1);
    final yearEnd = DateTime(year + 1, 1, 1);
    final daysInYear = yearEnd.difference(yearStart).inDays;

    // Count entries per month
    final entriesPerMonth = <int, int>{};
    for (final entry in entries) {
      final month = entry.occurredAt.month;
      entriesPerMonth[month] = (entriesPerMonth[month] ?? 0) + 1;
    }

    final markers = <MonthMarker>[];

    for (int month = 1; month <= 12; month++) {
      // Position at the 15th of each month (mid-month)
      final monthDate = DateTime(year, month, 15);
      final dayOfYear = monthDate.difference(yearStart).inDays;
      final progress = dayOfYear / daysInYear;

      final angle = progress * spiralRotations * 2 * math.pi - math.pi / 2;
      // Place markers slightly outside the spiral
      final radius = minRadius + (maxRadius - minRadius) * progress + 40;
      final position = Offset(
        math.cos(angle) * radius,
        math.sin(angle) * radius,
      );

      markers.add(MonthMarker(
        month: month,
        label: monthLabels[month - 1],
        position: position,
        entryCount: entriesPerMonth[month] ?? 0,
      ));
    }

    return markers;
  }

  /// Calculates the position along the spiral for a given date.
  static Offset positionForDate(DateTime date, int year) {
    final yearStart = DateTime(year, 1, 1);
    final yearEnd = DateTime(year + 1, 1, 1);
    final daysInYear = yearEnd.difference(yearStart).inDays;

    final dayOfYear = date.difference(yearStart).inDays;
    final progress = (dayOfYear / daysInYear).clamp(0.0, 1.0);

    final angle = progress * spiralRotations * 2 * math.pi - math.pi / 2;
    final radius = minRadius + (maxRadius - minRadius) * progress;

    return Offset(
      math.cos(angle) * radius,
      math.sin(angle) * radius,
    );
  }

  /// Determines if two consecutive stars should be connected.
  static bool shouldConnect(ConstellationStar a, ConstellationStar b) {
    final gap = b.occurredAt.difference(a.occurredAt).inDays;
    return gap <= maxGapDays;
  }

  /// Calculates star size based on entry content.
  static double _calculateSize(Entry entry) {
    double size = baseStarSize;

    // Larger for entries with more content
    if (entry.body != null && entry.body!.length > 100) {
      size += 2;
    }
    if (entry.hasPhotos) {
      size += 2;
    }
    if (entry.title != null && entry.title!.isNotEmpty) {
      size += 1;
    }
    if (entry.tags.isNotEmpty) {
      size += 1;
    }

    return size.clamp(6.0, 14.0);
  }

  /// Converts an entry ID to a stable phase value (0 to 2π).
  static double _hashToPhase(String id) {
    int hash = 0;
    for (int i = 0; i < id.length; i++) {
      hash = (hash * 31 + id.codeUnitAt(i)) & 0x7FFFFFFF;
    }
    return (hash % 1000) / 1000 * 2 * math.pi;
  }
}
