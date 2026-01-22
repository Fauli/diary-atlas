import 'dart:math';

import '../domain/entry.dart';

/// Computes similarity between diary entries for clustering.
///
/// Uses mood, tags, and time proximity to determine how similar entries are.
class SimilarityCalculator {
  /// Weights for different similarity components.
  /// From PLAN.md: wMood = 0.40, wTags = 0.40, wTime = 0.20
  static const double moodWeight = 0.40;
  static const double tagWeight = 0.40;
  static const double timeWeight = 0.20;

  /// Time decay half-life in days.
  /// Entries more than this many days apart have half the time similarity.
  static const double timeHalfLifeDays = 7.0;

  /// Computes the combined similarity between two entries.
  /// Returns a value between 0 (completely different) and 1 (identical).
  static double combinedSimilarity(Entry e1, Entry e2) {
    final moodSim = 1.0 - moodDistance(e1.mood, e2.mood);
    final tagSim = tagSimilarity(e1.tags, e1.objects, e2.tags, e2.objects);
    final timeSim = timeProximity(e1.occurredAt, e2.occurredAt);

    return moodWeight * moodSim + tagWeight * tagSim + timeWeight * timeSim;
  }

  /// Computes the distance between two moods in the valence-arousal space.
  /// Returns a value between 0 (identical) and 1 (maximally different).
  ///
  /// Mood values are in range [-1, 1] for both valence and arousal.
  /// Maximum distance is sqrt(8) ≈ 2.83 (corner to corner).
  static double moodDistance(Mood m1, Mood m2) {
    final dValence = m1.valence - m2.valence;
    final dArousal = m1.arousal - m2.arousal;
    final euclidean = sqrt(dValence * dValence + dArousal * dArousal);

    // Normalize to [0, 1] where max distance is sqrt(8) ≈ 2.83
    const maxDistance = 2.8284271247461903; // sqrt(8)
    return (euclidean / maxDistance).clamp(0.0, 1.0);
  }

  /// Computes the Jaccard similarity between tag/object sets.
  /// Returns a value between 0 (no overlap) and 1 (identical sets).
  static double tagSimilarity(
    List<String> tags1,
    List<String> objects1,
    List<String> tags2,
    List<String> objects2,
  ) {
    // Combine tags and objects into single sets
    final set1 = {...tags1.map((t) => t.toLowerCase()), ...objects1.map((o) => o.toLowerCase())};
    final set2 = {...tags2.map((t) => t.toLowerCase()), ...objects2.map((o) => o.toLowerCase())};

    if (set1.isEmpty && set2.isEmpty) {
      // Both empty - consider them similar (neutral)
      return 0.5;
    }

    if (set1.isEmpty || set2.isEmpty) {
      // One empty, one not - no similarity
      return 0.0;
    }

    // Jaccard coefficient: |intersection| / |union|
    final intersection = set1.intersection(set2).length;
    final union = set1.union(set2).length;

    return intersection / union;
  }

  /// Computes time proximity using exponential decay.
  /// Returns a value between 0 (very far apart) and 1 (same time).
  static double timeProximity(DateTime d1, DateTime d2) {
    final daysDiff = d1.difference(d2).inHours.abs() / 24.0;

    // Exponential decay: e^(-λt) where λ = ln(2)/halfLife
    final lambda = 0.693147 / timeHalfLifeDays; // ln(2) ≈ 0.693147
    return exp(-lambda * daysDiff);
  }

  /// Finds the most similar entry from a list.
  /// Returns null if entries is empty.
  static Entry? findMostSimilar(Entry target, List<Entry> entries) {
    if (entries.isEmpty) return null;

    Entry? bestMatch;
    double bestSimilarity = -1;

    for (final entry in entries) {
      if (entry.id == target.id) continue;

      final sim = combinedSimilarity(target, entry);
      if (sim > bestSimilarity) {
        bestSimilarity = sim;
        bestMatch = entry;
      }
    }

    return bestMatch;
  }

  /// Computes the average position (centroid) of a list of entries.
  /// Only considers entries that have atlas positions.
  static ({double x, double y})? computeCentroid(List<Entry> entries) {
    final positioned = entries.where((e) => e.atlasPosition != null).toList();
    if (positioned.isEmpty) return null;

    double sumX = 0;
    double sumY = 0;

    for (final entry in positioned) {
      sumX += entry.atlasPosition!.x;
      sumY += entry.atlasPosition!.y;
    }

    return (x: sumX / positioned.length, y: sumY / positioned.length);
  }

  /// Computes the average mood of a list of entries.
  static Mood computeAverageMood(List<Entry> entries) {
    if (entries.isEmpty) {
      return const Mood(valence: 0, arousal: 0);
    }

    double sumValence = 0;
    double sumArousal = 0;

    for (final entry in entries) {
      sumValence += entry.mood.valence;
      sumArousal += entry.mood.arousal;
    }

    return Mood(
      valence: sumValence / entries.length,
      arousal: sumArousal / entries.length,
    );
  }
}
