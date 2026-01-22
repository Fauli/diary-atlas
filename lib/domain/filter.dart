/// Filter criteria for diary entries.
///
/// This file has NO Flutter imports - domain layer is pure Dart.
library;

/// Represents a date range for filtering.
class DateRange {
  final DateTime start;
  final DateTime end;

  const DateRange({required this.start, required this.end});

  /// Creates a date range for today.
  factory DateRange.today() {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day);
    final end = start.add(const Duration(days: 1));
    return DateRange(start: start, end: end);
  }

  /// Creates a date range for this week.
  factory DateRange.thisWeek() {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day)
        .subtract(Duration(days: now.weekday - 1));
    final end = start.add(const Duration(days: 7));
    return DateRange(start: start, end: end);
  }

  /// Creates a date range for this month.
  factory DateRange.thisMonth() {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, 1);
    final end = DateTime(now.year, now.month + 1, 1);
    return DateRange(start: start, end: end);
  }

  /// Creates a date range for a specific month.
  factory DateRange.month(int year, int month) {
    final start = DateTime(year, month, 1);
    final end = DateTime(year, month + 1, 1);
    return DateRange(start: start, end: end);
  }

  /// Checks if a date is within this range.
  bool contains(DateTime date) {
    return !date.isBefore(start) && date.isBefore(end);
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DateRange && start == other.start && end == other.end;

  @override
  int get hashCode => Object.hash(start, end);

  @override
  String toString() => 'DateRange($start - $end)';
}

/// Represents a mood area for filtering (rectangle in valence-arousal space).
class MoodArea {
  final double minValence;
  final double maxValence;
  final double minArousal;
  final double maxArousal;

  const MoodArea({
    required this.minValence,
    required this.maxValence,
    required this.minArousal,
    required this.maxArousal,
  });

  /// All moods (full range).
  static const all = MoodArea(
    minValence: -1.0,
    maxValence: 1.0,
    minArousal: -1.0,
    maxArousal: 1.0,
  );

  /// Happy quadrant (positive valence, high arousal).
  static const happy = MoodArea(
    minValence: 0.0,
    maxValence: 1.0,
    minArousal: 0.0,
    maxArousal: 1.0,
  );

  /// Calm quadrant (positive valence, low arousal).
  static const calm = MoodArea(
    minValence: 0.0,
    maxValence: 1.0,
    minArousal: -1.0,
    maxArousal: 0.0,
  );

  /// Anxious quadrant (negative valence, high arousal).
  static const anxious = MoodArea(
    minValence: -1.0,
    maxValence: 0.0,
    minArousal: 0.0,
    maxArousal: 1.0,
  );

  /// Sad quadrant (negative valence, low arousal).
  static const sad = MoodArea(
    minValence: -1.0,
    maxValence: 0.0,
    minArousal: -1.0,
    maxArousal: 0.0,
  );

  /// Checks if a mood point is within this area.
  bool contains(double valence, double arousal) {
    return valence >= minValence &&
        valence <= maxValence &&
        arousal >= minArousal &&
        arousal <= maxArousal;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MoodArea &&
          minValence == other.minValence &&
          maxValence == other.maxValence &&
          minArousal == other.minArousal &&
          maxArousal == other.maxArousal;

  @override
  int get hashCode =>
      Object.hash(minValence, maxValence, minArousal, maxArousal);
}

/// Combined filter criteria for entries.
class FilterCriteria {
  final String? searchQuery;
  final DateRange? dateRange;
  final MoodArea? moodArea;
  final List<String> tags;

  const FilterCriteria({
    this.searchQuery,
    this.dateRange,
    this.moodArea,
    this.tags = const [],
  });

  /// No filters applied.
  static const none = FilterCriteria();

  /// Whether any filter is active.
  bool get hasFilters =>
      searchQuery != null ||
      dateRange != null ||
      moodArea != null ||
      tags.isNotEmpty;

  FilterCriteria copyWith({
    String? searchQuery,
    DateRange? dateRange,
    MoodArea? moodArea,
    List<String>? tags,
  }) {
    return FilterCriteria(
      searchQuery: searchQuery ?? this.searchQuery,
      dateRange: dateRange ?? this.dateRange,
      moodArea: moodArea ?? this.moodArea,
      tags: tags ?? this.tags,
    );
  }

  /// Creates a copy with a filter removed.
  FilterCriteria clearSearch() => FilterCriteria(
        dateRange: dateRange,
        moodArea: moodArea,
        tags: tags,
      );

  FilterCriteria clearDateRange() => FilterCriteria(
        searchQuery: searchQuery,
        moodArea: moodArea,
        tags: tags,
      );

  FilterCriteria clearMoodArea() => FilterCriteria(
        searchQuery: searchQuery,
        dateRange: dateRange,
        tags: tags,
      );

  FilterCriteria clearTags() => FilterCriteria(
        searchQuery: searchQuery,
        dateRange: dateRange,
        moodArea: moodArea,
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FilterCriteria &&
          searchQuery == other.searchQuery &&
          dateRange == other.dateRange &&
          moodArea == other.moodArea &&
          _listEquals(tags, other.tags);

  @override
  int get hashCode => Object.hash(searchQuery, dateRange, moodArea, tags);
}

bool _listEquals<T>(List<T> a, List<T> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
