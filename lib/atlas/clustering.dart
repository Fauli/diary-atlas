import '../domain/cluster.dart';
import '../domain/entry.dart';
import 'similarity.dart';

/// Result of a clustering operation.
class ClusteringResult {
  /// The cluster the entry was assigned to (or newly created).
  final Cluster cluster;

  /// Whether a new cluster was created.
  final bool isNewCluster;

  /// Similarity score to the assigned cluster (0 if new cluster).
  final double similarityScore;

  const ClusteringResult({
    required this.cluster,
    required this.isNewCluster,
    required this.similarityScore,
  });
}

/// Performs incremental clustering of diary entries.
///
/// This is the baseline clustering algorithm (non-AI) that groups entries
/// based on mood, tags, and time proximity.
class ClusteringService {
  /// Clustering algorithm version. Increment when weights/thresholds change.
  static const int clusteringVersion = 2;

  /// Minimum similarity threshold to join an existing cluster.
  /// If similarity is below this, a new cluster is created.
  ///
  /// With tag weight at 60% and tag overlap bonus of 1.3x,
  /// entries sharing tags typically score 0.6-0.8, while
  /// entries without shared tags score 0.2-0.4.
  static const double clusterThreshold = 0.55;

  /// Maximum number of entries to compare against when finding best cluster.
  /// Limits computation for large datasets.
  static const int maxComparisonEntries = 100;

  /// Assigns an entry to an existing cluster or creates a new one.
  ///
  /// Returns a [ClusteringResult] with the assigned/new cluster.
  static ClusteringResult assignToCluster({
    required Entry entry,
    required List<Cluster> existingClusters,
    required List<Entry> allEntries,
  }) {
    if (existingClusters.isEmpty) {
      // No clusters exist - create the first one
      return _createNewCluster(entry);
    }

    // Find entries in each cluster for similarity comparison
    final clusterScores = <Cluster, double>{};

    for (final cluster in existingClusters) {
      final clusterEntries = allEntries
          .where((e) => cluster.memberIds.contains(e.id))
          .take(maxComparisonEntries)
          .toList();

      if (clusterEntries.isEmpty) continue;

      // Compute average similarity to cluster members
      double totalSim = 0;
      for (final clusterEntry in clusterEntries) {
        totalSim += SimilarityCalculator.combinedSimilarity(entry, clusterEntry);
      }
      final avgSim = totalSim / clusterEntries.length;
      clusterScores[cluster] = avgSim;
    }

    if (clusterScores.isEmpty) {
      return _createNewCluster(entry);
    }

    // Find best matching cluster
    Cluster? bestCluster;
    double bestScore = 0;

    for (final entry in clusterScores.entries) {
      if (entry.value > bestScore) {
        bestScore = entry.value;
        bestCluster = entry.key;
      }
    }

    // Check if similarity meets threshold
    if (bestCluster != null && bestScore >= clusterThreshold) {
      // Add to existing cluster
      final updatedCluster = bestCluster.addMember(entry.id);
      return ClusteringResult(
        cluster: updatedCluster,
        isNewCluster: false,
        similarityScore: bestScore,
      );
    }

    // Similarity too low - create new cluster
    return _createNewCluster(entry);
  }

  /// Creates a new cluster for the entry (public API for manual moves).
  static Cluster createNewCluster({
    required Entry entry,
    required List<Cluster> existingClusters,
  }) {
    return _createNewCluster(entry).cluster;
  }

  /// Creates a new cluster for the entry.
  static ClusteringResult _createNewCluster(Entry entry) {
    // Generate label from entry tags/title
    final label = _generateClusterLabel(entry);

    // Determine palette based on mood
    final palette = _moodToPalette(entry.mood);

    final cluster = Cluster.create(
      label: label,
      centroidX: 0, // Will be updated by layout
      centroidY: 0,
      memberIds: [entry.id],
      style: ClusterStyle(palette: palette),
    );

    return ClusteringResult(
      cluster: cluster,
      isNewCluster: true,
      similarityScore: 0,
    );
  }

  /// Generates a label for a cluster based on its entries.
  static String? _generateClusterLabel(Entry entry) {
    // Use first tag if available
    if (entry.tags.isNotEmpty) {
      return entry.tags.first;
    }

    // Use mood label if available
    if (entry.mood.label != null && entry.mood.label!.isNotEmpty) {
      return entry.mood.label;
    }

    return null;
  }

  /// Maps mood to a palette name.
  static String _moodToPalette(Mood mood) {
    // Quadrant-based palette selection
    if (mood.valence >= 0 && mood.arousal >= 0) {
      return 'warm'; // Happy, energetic
    } else if (mood.valence >= 0 && mood.arousal < 0) {
      return 'calm'; // Peaceful, content
    } else if (mood.valence < 0 && mood.arousal >= 0) {
      return 'intense'; // Angry, anxious
    } else {
      return 'cool'; // Sad, melancholic
    }
  }

  /// Recalculates the centroid of a cluster based on its members' positions.
  static Cluster recalculateCentroid(Cluster cluster, List<Entry> entries) {
    final members = entries.where((e) => cluster.memberIds.contains(e.id)).toList();
    final centroid = SimilarityCalculator.computeCentroid(members);

    if (centroid == null) return cluster;

    return cluster.updateCentroid(centroid.x, centroid.y);
  }

  /// Updates the label of a cluster based on common tags among members.
  static Cluster updateClusterLabel(Cluster cluster, List<Entry> entries) {
    final members = entries.where((e) => cluster.memberIds.contains(e.id)).toList();
    if (members.isEmpty) return cluster;

    // Count tag frequencies
    final tagCounts = <String, int>{};
    for (final entry in members) {
      for (final tag in entry.tags) {
        tagCounts[tag] = (tagCounts[tag] ?? 0) + 1;
      }
    }

    if (tagCounts.isEmpty) return cluster;

    // Find most common tag
    String? topTag;
    int topCount = 0;
    for (final entry in tagCounts.entries) {
      if (entry.value > topCount) {
        topCount = entry.value;
        topTag = entry.key;
      }
    }

    if (topTag == null) return cluster;

    return cluster.copyWith(label: topTag);
  }

  /// Rebuilds all clusters from scratch.
  ///
  /// This is a recovery operation that should only be used when
  /// cluster data is corrupted or needs to be regenerated.
  static List<Cluster> rebuildAllClusters(List<Entry> entries) {
    if (entries.isEmpty) return [];

    final clusters = <Cluster>[];

    for (final entry in entries) {
      final result = assignToCluster(
        entry: entry,
        existingClusters: clusters,
        allEntries: entries,
      );

      if (result.isNewCluster) {
        clusters.add(result.cluster);
      } else {
        // Update existing cluster in list
        final index = clusters.indexWhere((c) => c.id == result.cluster.id);
        if (index >= 0) {
          clusters[index] = result.cluster;
        }
      }
    }

    // Update cluster labels based on most common tag among members
    final updatedClusters = <Cluster>[];
    for (final cluster in clusters) {
      var updated = updateClusterLabel(cluster, entries);
      updated = recalculateCentroid(updated, entries);
      updatedClusters.add(updated);
    }

    return updatedClusters;
  }
}
