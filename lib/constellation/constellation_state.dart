import 'package:flutter/painting.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/entry.dart';
import '../ui/diary/diary_screen.dart' show entryRepositoryProvider;
import 'constellation_layout.dart';

/// A star in the constellation representing a diary entry.
class ConstellationStar {
  final String entryId;
  final Offset position;
  final Color color;
  final double size;
  final bool hasPhotos;
  final String? title;
  final double twinklePhase;
  final DateTime occurredAt;

  const ConstellationStar({
    required this.entryId,
    required this.position,
    required this.color,
    required this.size,
    required this.hasPhotos,
    this.title,
    required this.twinklePhase,
    required this.occurredAt,
  });
}

/// Month marker for the spiral.
class MonthMarker {
  final int month;
  final String label;
  final Offset position;
  final int entryCount;

  const MonthMarker({
    required this.month,
    required this.label,
    required this.position,
    required this.entryCount,
  });
}

/// State for the constellation view.
class ConstellationState {
  final int year;
  final List<ConstellationStar> stars;
  final List<MonthMarker> monthMarkers;
  final String? selectedStarId;
  final Offset center;
  final double zoom;
  final bool isLoading;

  const ConstellationState({
    required this.year,
    this.stars = const [],
    this.monthMarkers = const [],
    this.selectedStarId,
    this.center = Offset.zero,
    this.zoom = 1.0,
    this.isLoading = false,
  });

  ConstellationState copyWith({
    int? year,
    List<ConstellationStar>? stars,
    List<MonthMarker>? monthMarkers,
    String? selectedStarId,
    Offset? center,
    double? zoom,
    bool? isLoading,
  }) {
    return ConstellationState(
      year: year ?? this.year,
      stars: stars ?? this.stars,
      monthMarkers: monthMarkers ?? this.monthMarkers,
      selectedStarId: selectedStarId,
      center: center ?? this.center,
      zoom: zoom ?? this.zoom,
      isLoading: isLoading ?? this.isLoading,
    );
  }

  /// Clears the selection.
  ConstellationState clearSelection() {
    return ConstellationState(
      year: year,
      stars: stars,
      monthMarkers: monthMarkers,
      selectedStarId: null,
      center: center,
      zoom: zoom,
      isLoading: isLoading,
    );
  }

  /// Converts world coordinates to screen coordinates.
  Offset worldToScreen(Offset world, Size screenSize) {
    final screenCenter = Offset(screenSize.width / 2, screenSize.height / 2);
    return (world - center) * zoom + screenCenter;
  }

  /// Converts screen coordinates to world coordinates.
  Offset screenToWorld(Offset screen, Size screenSize) {
    final screenCenter = Offset(screenSize.width / 2, screenSize.height / 2);
    return (screen - screenCenter) / zoom + center;
  }

  /// Hit tests for a star at the given screen position.
  ConstellationStar? hitTest(Offset screenPos, Size screenSize) {
    const hitRadius = 24.0;
    for (final star in stars.reversed) {
      final starScreen = worldToScreen(star.position, screenSize);
      if ((starScreen - screenPos).distance < hitRadius) {
        return star;
      }
    }
    return null;
  }
}

/// Provider for the selected year.
final constellationYearProvider = StateProvider<int>((ref) {
  return DateTime.now().year;
});

/// Provider for entries in the selected year.
final yearEntriesProvider = FutureProvider<List<Entry>>((ref) async {
  final year = ref.watch(constellationYearProvider);
  final repository = ref.watch(entryRepositoryProvider);

  final start = DateTime(year, 1, 1);
  final end = DateTime(year + 1, 1, 1);

  return repository.getByDateRange(start, end);
});

/// Provider for available years with entries.
final availableYearsProvider = FutureProvider<List<int>>((ref) async {
  final repository = ref.watch(entryRepositoryProvider);
  final allEntries = await repository.getAll();

  final years = <int>{};
  for (final entry in allEntries) {
    years.add(entry.occurredAt.year);
  }

  final sortedYears = years.toList()..sort();
  if (sortedYears.isEmpty) {
    sortedYears.add(DateTime.now().year);
  }
  return sortedYears;
});

/// State notifier for the constellation view.
class ConstellationStateNotifier extends StateNotifier<ConstellationState> {
  final Ref _ref;

  ConstellationStateNotifier(this._ref)
      : super(ConstellationState(year: DateTime.now().year, isLoading: true));

  /// Initializes the constellation for the given year.
  Future<void> initialize(int year) async {
    state = state.copyWith(year: year, isLoading: true);

    final repository = _ref.read(entryRepositoryProvider);
    final start = DateTime(year, 1, 1);
    final end = DateTime(year + 1, 1, 1);
    final entries = await repository.getByDateRange(start, end);

    final stars = ConstellationLayout.layoutStars(entries, year);
    final monthMarkers = ConstellationLayout.computeMonthMarkers(year, entries);

    state = state.copyWith(
      year: year,
      stars: stars,
      monthMarkers: monthMarkers,
      isLoading: false,
      center: Offset.zero,
      zoom: 1.0,
      selectedStarId: null,
    );
  }

  /// Updates the viewport center (pan).
  void pan(Offset delta) {
    state = state.copyWith(center: state.center - delta / state.zoom);
  }

  /// Zooms at a focal point.
  void zoomAt(double newZoom, Offset focalPoint, Size screenSize) {
    final clampedZoom = newZoom.clamp(0.5, 2.5);
    if (clampedZoom == state.zoom) return;

    final worldFocal = state.screenToWorld(focalPoint, screenSize);
    final screenCenter = Offset(screenSize.width / 2, screenSize.height / 2);
    final newCenter = worldFocal - (focalPoint - screenCenter) / clampedZoom;

    state = state.copyWith(zoom: clampedZoom, center: newCenter);
  }

  /// Selects a star.
  void selectStar(String? starId) {
    state = state.copyWith(selectedStarId: starId);
  }

  /// Clears the selection.
  void clearSelection() {
    state = state.clearSelection();
  }

  /// Resets the view to center.
  void resetView() {
    state = state.copyWith(center: Offset.zero, zoom: 1.0);
  }
}

/// Provider for the constellation state.
final constellationStateProvider =
    StateNotifierProvider<ConstellationStateNotifier, ConstellationState>((ref) {
  return ConstellationStateNotifier(ref);
});
