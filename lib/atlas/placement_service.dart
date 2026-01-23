import 'package:shared_preferences/shared_preferences.dart';

import '../data/repositories/cluster_repository.dart';
import '../data/repositories/entry_repository.dart';
import '../domain/cluster.dart';
import '../domain/entry.dart';
import 'clustering.dart';
import 'layout.dart';

/// Service for placing entries in the atlas.
///
/// Coordinates clustering and layout to assign positions to new entries.
class PlacementService {
  final EntryRepository _entryRepository;
  final ClusterRepository _clusterRepository;

  PlacementService({
    required EntryRepository entryRepository,
    required ClusterRepository clusterRepository,
  })  : _entryRepository = entryRepository,
        _clusterRepository = clusterRepository;

  /// Places a new entry in the atlas.
  ///
  /// 1. Assigns the entry to a cluster (or creates a new one)
  /// 2. Computes a position for the entry
  /// 3. Updates the entry and cluster in the database
  ///
  /// Returns the entry with its atlas position set.
  Future<Entry> placeEntry(Entry entry) async {
    // Get existing data
    final allEntries = await _entryRepository.getAll();
    final existingClusters = await _clusterRepository.getAll();

    // Assign to cluster
    final clusterResult = ClusteringService.assignToCluster(
      entry: entry,
      existingClusters: existingClusters,
      allEntries: allEntries,
    );

    // Compute position
    final position = LayoutService.placeNewEntry(
      entry: entry,
      cluster: clusterResult.cluster,
      existingEntries: allEntries,
      existingClusters: existingClusters,
    );

    // Update cluster centroid if new cluster
    Cluster cluster = clusterResult.cluster;
    if (clusterResult.isNewCluster) {
      cluster = cluster.updateCentroid(position.x, position.y);
    }

    // Save/update cluster
    await _clusterRepository.upsert(cluster);

    // Update entry with position
    await _entryRepository.updateAtlasPosition(
      entry.id,
      x: position.x,
      y: position.y,
      clusterId: cluster.id,
    );

    // Return entry with updated position
    return entry.copyWith(
      atlasPosition: AtlasPosition(
        x: position.x,
        y: position.y,
        clusterId: cluster.id,
      ),
    );
  }

  /// Re-places an entry after it has been edited.
  ///
  /// May move the entry to a different cluster if similarity changed significantly.
  Future<Entry> replaceEntry(Entry entry) async {
    // Remove from current cluster
    final currentCluster = await _clusterRepository.findClusterForEntry(entry.id);
    if (currentCluster != null) {
      await _clusterRepository.removeMember(currentCluster.id, entry.id);

      // Clean up empty cluster
      if (currentCluster.memberIds.length <= 1) {
        await _clusterRepository.delete(currentCluster.id);
      }
    }

    // Re-place the entry
    return placeEntry(entry);
  }

  /// Removes an entry from the atlas (when deleted).
  Future<void> removeEntry(String entryId) async {
    final cluster = await _clusterRepository.findClusterForEntry(entryId);
    if (cluster != null) {
      await _clusterRepository.removeMember(cluster.id, entryId);

      // Clean up empty cluster
      if (cluster.memberIds.length <= 1) {
        await _clusterRepository.delete(cluster.id);
      }
    }
  }

  /// Rebuilds the entire atlas layout from scratch.
  ///
  /// Use only for recovery or when cluster data is corrupted.
  Future<void> rebuildAll() async {
    final entries = await _entryRepository.getAll();

    // Clear existing clusters
    await _clusterRepository.deleteAll();

    // Clear atlas positions from all entries
    for (final entry in entries) {
      if (entry.atlasPosition != null) {
        await _entryRepository.updateAtlasPosition(entry.id, x: null, y: null, clusterId: null);
      }
    }

    // Re-fetch entries without positions
    final cleanEntries = await _entryRepository.getAll();

    // Place each entry
    for (final entry in cleanEntries) {
      await placeEntry(entry);
    }

    // Update cluster labels based on member tags
    final clusters = await _clusterRepository.getAll();
    final allEntries = await _entryRepository.getAll();
    for (final cluster in clusters) {
      final updated = ClusteringService.updateClusterLabel(cluster, allEntries);
      await _clusterRepository.upsert(updated);
    }
  }

  /// Places all entries that don't have positions yet.
  Future<int> placeUnpositionedEntries() async {
    final entries = await _entryRepository.getAll();
    int placed = 0;

    for (final entry in entries) {
      if (entry.atlasPosition == null) {
        await placeEntry(entry);
        placed++;
      }
    }

    return placed;
  }

  /// Checks if atlas needs rebuild due to algorithm version change.
  Future<bool> needsRebuild() async {
    final prefs = await SharedPreferences.getInstance();
    final lastVersion = prefs.getInt('clustering_version') ?? 0;
    return lastVersion < ClusteringService.clusteringVersion;
  }

  /// Marks the atlas as rebuilt with current algorithm version.
  Future<void> markRebuilt() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('clustering_version', ClusteringService.clusteringVersion);
  }

  /// Gets the count of entries for rebuild decision.
  Future<int> getEntryCount() async {
    final entries = await _entryRepository.getAll();
    return entries.length;
  }

  /// Manually moves an entry to a specific cluster.
  ///
  /// This sets the manual override flag to prevent AI from reassigning.
  /// Use [clusterId] of null to create a new cluster for this entry.
  Future<Entry> moveEntryToCluster(Entry entry, String? targetClusterId) async {
    // Remove from current cluster
    final currentCluster = await _clusterRepository.findClusterForEntry(entry.id);
    if (currentCluster != null) {
      await _clusterRepository.removeMember(currentCluster.id, entry.id);

      // Clean up empty cluster
      if (currentCluster.memberIds.length <= 1) {
        await _clusterRepository.delete(currentCluster.id);
      }
    }

    Cluster targetCluster;
    double x, y;

    if (targetClusterId != null) {
      // Move to existing cluster
      final existing = await _clusterRepository.getById(targetClusterId);
      if (existing == null) {
        throw ArgumentError('Cluster $targetClusterId not found');
      }
      targetCluster = existing.addMember(entry.id);

      // Position near the cluster centroid
      final allEntries = await _entryRepository.getAll();
      final existingClusters = await _clusterRepository.getAll();
      final position = LayoutService.placeNewEntry(
        entry: entry,
        cluster: targetCluster,
        existingEntries: allEntries,
        existingClusters: existingClusters,
      );
      x = position.x;
      y = position.y;
    } else {
      // Create a new single-entry cluster
      final allEntries = await _entryRepository.getAll();
      final existingClusters = await _clusterRepository.getAll();

      targetCluster = ClusteringService.createNewCluster(
        entry: entry,
        existingClusters: existingClusters,
      );

      // Position the new cluster away from existing ones
      final position = LayoutService.placeNewEntry(
        entry: entry,
        cluster: targetCluster,
        existingEntries: allEntries,
        existingClusters: existingClusters,
      );
      x = position.x;
      y = position.y;

      targetCluster = targetCluster.updateCentroid(x, y);
    }

    // Save cluster
    await _clusterRepository.upsert(targetCluster);

    // Update entry position and mark as manual override
    await _entryRepository.updateAtlasPosition(
      entry.id,
      x: x,
      y: y,
      clusterId: targetCluster.id,
    );
    await _entryRepository.setManualClusterOverride(entry.id, true);

    return entry.copyWith(
      atlasPosition: AtlasPosition(
        x: x,
        y: y,
        clusterId: targetCluster.id,
      ),
      manualClusterOverride: true,
    );
  }

  /// Gets all clusters for manual move UI.
  Future<List<Cluster>> getAllClusters() async {
    return _clusterRepository.getAll();
  }
}
