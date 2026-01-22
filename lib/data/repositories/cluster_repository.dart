import 'dart:convert';

import 'package:drift/drift.dart';

import '../../domain/cluster.dart' as domain;
import '../db.dart';

/// Repository for atlas clusters.
///
/// Clusters are metadata for atlas rendering - they can be fully regenerated
/// from entry data if needed.
class ClusterRepository {
  final AppDatabase _db;

  ClusterRepository(this._db);

  /// Creates a new cluster.
  Future<void> create(domain.Cluster cluster) async {
    await _db.into(_db.clusters).insert(_toCompanion(cluster));
  }

  /// Updates an existing cluster.
  Future<void> update(domain.Cluster cluster) async {
    await (_db.update(_db.clusters)..where((c) => c.id.equals(cluster.id)))
        .write(_toCompanion(cluster));
  }

  /// Deletes a cluster by ID.
  Future<void> delete(String id) async {
    await (_db.delete(_db.clusters)..where((c) => c.id.equals(id))).go();
  }

  /// Gets a cluster by ID.
  Future<domain.Cluster?> getById(String id) async {
    final row = await (_db.select(_db.clusters)..where((c) => c.id.equals(id)))
        .getSingleOrNull();
    if (row == null) return null;
    return _fromRow(row);
  }

  /// Gets all clusters.
  Future<List<domain.Cluster>> getAll() async {
    final rows = await _db.select(_db.clusters).get();
    return rows.map(_fromRow).toList();
  }

  /// Watches all clusters as a stream.
  Stream<List<domain.Cluster>> watchAll() {
    return _db.select(_db.clusters).watch().map(
          (rows) => rows.map(_fromRow).toList(),
        );
  }

  /// Gets all members (entry IDs) of a cluster.
  Future<List<String>> getClusterMembers(String clusterId) async {
    final cluster = await getById(clusterId);
    return cluster?.memberIds ?? [];
  }

  /// Adds an entry to a cluster.
  Future<void> addMember(String clusterId, String entryId) async {
    final cluster = await getById(clusterId);
    if (cluster == null) return;

    final updatedCluster = cluster.addMember(entryId);
    await update(updatedCluster);
  }

  /// Removes an entry from a cluster.
  Future<void> removeMember(String clusterId, String entryId) async {
    final cluster = await getById(clusterId);
    if (cluster == null) return;

    final updatedCluster = cluster.removeMember(entryId);
    await update(updatedCluster);
  }

  /// Updates the centroid of a cluster.
  Future<void> updateCentroid(String clusterId, double x, double y) async {
    await (_db.update(_db.clusters)..where((c) => c.id.equals(clusterId)))
        .write(ClustersCompanion(
      centroidX: Value(x),
      centroidY: Value(y),
      updatedAt: Value(DateTime.now()),
    ));
  }

  /// Deletes all clusters (for rebuilding).
  Future<void> deleteAll() async {
    await _db.delete(_db.clusters).go();
  }

  /// Creates or updates a cluster.
  Future<void> upsert(domain.Cluster cluster) async {
    await _db.into(_db.clusters).insertOnConflictUpdate(_toCompanion(cluster));
  }

  /// Finds the cluster containing a specific entry.
  Future<domain.Cluster?> findClusterForEntry(String entryId) async {
    final clusters = await getAll();
    for (final cluster in clusters) {
      if (cluster.memberIds.contains(entryId)) {
        return cluster;
      }
    }
    return null;
  }

  /// Replaces all clusters (used for rebuild operations).
  Future<void> replaceAll(List<domain.Cluster> clusters) async {
    await _db.transaction(() async {
      await _db.delete(_db.clusters).go();
      for (final cluster in clusters) {
        await _db.into(_db.clusters).insert(_toCompanion(cluster));
      }
    });
  }

  /// Converts a Cluster to a database companion.
  ClustersCompanion _toCompanion(domain.Cluster cluster) {
    return ClustersCompanion.insert(
      id: cluster.id,
      label: Value(cluster.label),
      centroidX: cluster.centroidX,
      centroidY: cluster.centroidY,
      memberIds: Value(jsonEncode(cluster.memberIds)),
      palette: Value(cluster.style.palette),
      regionType: Value(cluster.style.regionType),
      createdAt: cluster.createdAt,
      updatedAt: cluster.updatedAt,
      isAiGenerated: Value(cluster.isAiGenerated),
      aiExplanation: Value(cluster.aiExplanation),
    );
  }

  /// Converts a database row to a Cluster.
  domain.Cluster _fromRow(Cluster row) {
    return domain.Cluster(
      id: row.id,
      label: row.label,
      centroidX: row.centroidX,
      centroidY: row.centroidY,
      memberIds: (jsonDecode(row.memberIds) as List).cast<String>(),
      style: domain.ClusterStyle(
        palette: row.palette,
        regionType: row.regionType,
      ),
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
      isAiGenerated: row.isAiGenerated,
      aiExplanation: row.aiExplanation,
    );
  }
}
