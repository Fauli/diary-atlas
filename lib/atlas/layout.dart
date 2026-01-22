import 'dart:math';

import '../domain/cluster.dart';
import '../domain/entry.dart';

/// Position result from layout computation.
class LayoutPosition {
  final double x;
  final double y;

  const LayoutPosition(this.x, this.y);

  @override
  String toString() => 'LayoutPosition($x, $y)';
}

/// Handles placement of entries in the atlas.
///
/// Places entries near their cluster centroid while avoiding overlaps
/// and maintaining a visually pleasing layout.
class LayoutService {
  /// Minimum distance between nodes.
  static const double nodeSpacing = 60.0;

  /// Maximum distance from cluster centroid for new entries.
  static const double maxClusterRadius = 200.0;

  /// Distance between cluster centroids.
  static const double clusterSpacing = 400.0;

  /// Random generator for deterministic placement.
  /// Uses entry ID hash as seed for consistency.
  static Random _randomForEntry(String entryId) {
    return Random(entryId.hashCode);
  }

  /// Places a new entry in the atlas.
  ///
  /// If the entry belongs to a cluster, it's placed near the cluster centroid.
  /// Otherwise, it's placed in a new location based on existing entries.
  static LayoutPosition placeNewEntry({
    required Entry entry,
    required Cluster? cluster,
    required List<Entry> existingEntries,
    required List<Cluster> existingClusters,
  }) {
    if (cluster != null && cluster.memberIds.length > 1) {
      // Place near cluster centroid
      return _placeNearCentroid(
        entry: entry,
        cluster: cluster,
        existingEntries: existingEntries,
      );
    }

    // New cluster or first entry - find a good position
    return _placeNewCluster(
      entry: entry,
      existingClusters: existingClusters,
    );
  }

  /// Places an entry near its cluster's centroid.
  static LayoutPosition _placeNearCentroid({
    required Entry entry,
    required Cluster cluster,
    required List<Entry> existingEntries,
  }) {
    final random = _randomForEntry(entry.id);
    final centroidX = cluster.centroidX;
    final centroidY = cluster.centroidY;

    // Get positions of other entries in the cluster
    final clusterEntries = existingEntries
        .where((e) =>
            cluster.memberIds.contains(e.id) &&
            e.atlasPosition != null &&
            e.id != entry.id)
        .toList();

    // Try to find a non-overlapping position
    for (int attempt = 0; attempt < 20; attempt++) {
      // Spiral outward from centroid
      final angle = random.nextDouble() * 2 * pi;
      final radius = nodeSpacing + random.nextDouble() * maxClusterRadius * (attempt / 20);

      final x = centroidX + cos(angle) * radius;
      final y = centroidY + sin(angle) * radius;

      if (_isPositionValid(x, y, clusterEntries)) {
        return LayoutPosition(x, y);
      }
    }

    // Fallback: place at angle based on entry count
    final memberCount = cluster.memberIds.length;
    final angle = (memberCount * 0.618033988749895) * 2 * pi; // Golden ratio
    final radius = nodeSpacing * sqrt(memberCount.toDouble());

    return LayoutPosition(
      centroidX + cos(angle) * radius,
      centroidY + sin(angle) * radius,
    );
  }

  /// Places the centroid for a new cluster.
  static LayoutPosition _placeNewCluster({
    required Entry entry,
    required List<Cluster> existingClusters,
  }) {
    if (existingClusters.isEmpty) {
      // First cluster - place at origin
      return const LayoutPosition(0, 0);
    }

    final random = _randomForEntry(entry.id);

    // Find a position away from existing clusters
    for (int attempt = 0; attempt < 30; attempt++) {
      final angle = random.nextDouble() * 2 * pi;
      final radius = clusterSpacing * (1 + attempt * 0.5);

      // Start from a random existing cluster's position
      final baseCluster = existingClusters[random.nextInt(existingClusters.length)];
      final x = baseCluster.centroidX + cos(angle) * radius;
      final y = baseCluster.centroidY + sin(angle) * radius;

      if (_isClusterPositionValid(x, y, existingClusters)) {
        return LayoutPosition(x, y);
      }
    }

    // Fallback: place in a spiral pattern
    final clusterCount = existingClusters.length;
    final angle = clusterCount * 2.399963229728653; // Golden angle in radians
    final radius = clusterSpacing * sqrt(clusterCount.toDouble());

    return LayoutPosition(cos(angle) * radius, sin(angle) * radius);
  }

  /// Checks if a position is valid (not too close to existing entries).
  static bool _isPositionValid(double x, double y, List<Entry> entries) {
    for (final entry in entries) {
      if (entry.atlasPosition == null) continue;

      final dx = x - entry.atlasPosition!.x;
      final dy = y - entry.atlasPosition!.y;
      final distance = sqrt(dx * dx + dy * dy);

      if (distance < nodeSpacing) {
        return false;
      }
    }
    return true;
  }

  /// Checks if a cluster position is valid.
  static bool _isClusterPositionValid(double x, double y, List<Cluster> clusters) {
    for (final cluster in clusters) {
      final dx = x - cluster.centroidX;
      final dy = y - cluster.centroidY;
      final distance = sqrt(dx * dx + dy * dy);

      if (distance < clusterSpacing * 0.8) {
        return false;
      }
    }
    return true;
  }

  /// Performs local relaxation to improve layout within a cluster.
  ///
  /// Uses a simple force-directed approach to push overlapping nodes apart.
  static List<LayoutPosition> relaxCluster({
    required Cluster cluster,
    required List<Entry> entries,
    int iterations = 10,
  }) {
    final clusterEntries = entries
        .where((e) => cluster.memberIds.contains(e.id) && e.atlasPosition != null)
        .toList();

    if (clusterEntries.length < 2) {
      return clusterEntries
          .map((e) => LayoutPosition(e.atlasPosition!.x, e.atlasPosition!.y))
          .toList();
    }

    // Copy positions for manipulation
    final positions = clusterEntries
        .map((e) => [e.atlasPosition!.x, e.atlasPosition!.y])
        .toList();

    // Force-directed relaxation
    for (int iter = 0; iter < iterations; iter++) {
      for (int i = 0; i < positions.length; i++) {
        double forceX = 0;
        double forceY = 0;

        for (int j = 0; j < positions.length; j++) {
          if (i == j) continue;

          final dx = positions[i][0] - positions[j][0];
          final dy = positions[i][1] - positions[j][1];
          final distance = sqrt(dx * dx + dy * dy);

          if (distance < nodeSpacing && distance > 0) {
            // Repulsive force
            final force = (nodeSpacing - distance) / nodeSpacing;
            forceX += (dx / distance) * force * 10;
            forceY += (dy / distance) * force * 10;
          }
        }

        // Pull toward centroid (gentle)
        final dCentroidX = cluster.centroidX - positions[i][0];
        final dCentroidY = cluster.centroidY - positions[i][1];
        final centroidDist = sqrt(dCentroidX * dCentroidX + dCentroidY * dCentroidY);

        if (centroidDist > maxClusterRadius) {
          forceX += dCentroidX * 0.1;
          forceY += dCentroidY * 0.1;
        }

        // Apply forces
        positions[i][0] += forceX;
        positions[i][1] += forceY;
      }
    }

    return positions.map((p) => LayoutPosition(p[0], p[1])).toList();
  }

  /// Computes the bounds of all positioned entries.
  static ({double minX, double minY, double maxX, double maxY})? computeBounds(
    List<Entry> entries,
  ) {
    final positioned = entries.where((e) => e.atlasPosition != null).toList();
    if (positioned.isEmpty) return null;

    double minX = double.infinity;
    double minY = double.infinity;
    double maxX = double.negativeInfinity;
    double maxY = double.negativeInfinity;

    for (final entry in positioned) {
      final pos = entry.atlasPosition!;
      minX = min(minX, pos.x);
      minY = min(minY, pos.y);
      maxX = max(maxX, pos.x);
      maxY = max(maxY, pos.y);
    }

    return (minX: minX, minY: minY, maxX: maxX, maxY: maxY);
  }
}
