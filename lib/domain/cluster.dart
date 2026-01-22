/// Domain model for atlas clusters.
///
/// This file has NO Flutter imports - domain layer is pure Dart.
///
/// Clusters exist only to support atlas rendering.
/// They can be regenerated from entries.
/// Deleting all clusters must NOT lose diary content.
library;

/// Visual style for a cluster region.
class ClusterStyle {
  final String palette;
  final String regionType;

  const ClusterStyle({
    required this.palette,
    this.regionType = 'island',
  });

  static const defaultStyle = ClusterStyle(palette: 'neutral');

  ClusterStyle copyWith({
    String? palette,
    String? regionType,
  }) {
    return ClusterStyle(
      palette: palette ?? this.palette,
      regionType: regionType ?? this.regionType,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ClusterStyle &&
          palette == other.palette &&
          regionType == other.regionType;

  @override
  int get hashCode => Object.hash(palette, regionType);

  @override
  String toString() => 'ClusterStyle(palette: $palette, regionType: $regionType)';
}

/// A cluster of related entries in the atlas.
///
/// Clusters are metadata for atlas rendering - they do not own the meaning
/// of entries and can be fully regenerated from entry data.
class Cluster {
  final String id;
  final String? label;
  final double centroidX;
  final double centroidY;
  final List<String> memberIds;
  final ClusterStyle style;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Whether this cluster was created by AI (vs baseline clustering).
  final bool isAiGenerated;

  /// Explanation data for AI clusters (e.g., "similar words: snow, walk").
  final String? aiExplanation;

  Cluster({
    required this.id,
    this.label,
    required this.centroidX,
    required this.centroidY,
    List<String>? memberIds,
    ClusterStyle? style,
    required this.createdAt,
    required this.updatedAt,
    this.isAiGenerated = false,
    this.aiExplanation,
  })  : memberIds = List.unmodifiable(memberIds ?? const []),
        style = style ?? ClusterStyle.defaultStyle;

  /// Creates a new cluster with a generated ID and current timestamps.
  factory Cluster.create({
    String? label,
    required double centroidX,
    required double centroidY,
    List<String>? memberIds,
    ClusterStyle? style,
    bool isAiGenerated = false,
    String? aiExplanation,
  }) {
    final now = DateTime.now();
    return Cluster(
      id: _generateId(),
      label: label,
      centroidX: centroidX,
      centroidY: centroidY,
      memberIds: memberIds,
      style: style,
      createdAt: now,
      updatedAt: now,
      isAiGenerated: isAiGenerated,
      aiExplanation: aiExplanation,
    );
  }

  Cluster copyWith({
    String? id,
    String? label,
    double? centroidX,
    double? centroidY,
    List<String>? memberIds,
    ClusterStyle? style,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isAiGenerated,
    String? aiExplanation,
  }) {
    return Cluster(
      id: id ?? this.id,
      label: label ?? this.label,
      centroidX: centroidX ?? this.centroidX,
      centroidY: centroidY ?? this.centroidY,
      memberIds: memberIds ?? this.memberIds,
      style: style ?? this.style,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? DateTime.now(),
      isAiGenerated: isAiGenerated ?? this.isAiGenerated,
      aiExplanation: aiExplanation ?? this.aiExplanation,
    );
  }

  /// Number of entries in this cluster.
  int get size => memberIds.length;

  /// Whether this cluster is empty.
  bool get isEmpty => memberIds.isEmpty;

  /// Adds an entry to this cluster, returning a new cluster.
  Cluster addMember(String entryId) {
    if (memberIds.contains(entryId)) return this;
    return copyWith(memberIds: [...memberIds, entryId]);
  }

  /// Removes an entry from this cluster, returning a new cluster.
  Cluster removeMember(String entryId) {
    if (!memberIds.contains(entryId)) return this;
    return copyWith(memberIds: memberIds.where((id) => id != entryId).toList());
  }

  /// Updates the centroid based on new coordinates.
  Cluster updateCentroid(double x, double y) {
    return copyWith(centroidX: x, centroidY: y);
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is Cluster && id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() =>
      'Cluster(id: $id, label: $label, members: ${memberIds.length})';
}

/// Simple ID generation.
String _generateId() {
  final now = DateTime.now();
  return 'cluster-${now.millisecondsSinceEpoch}-${now.microsecond}';
}
