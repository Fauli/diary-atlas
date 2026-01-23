import 'dart:math' as math;
import 'dart:ui';

import '../domain/entry.dart';
import '../domain/cluster.dart';
import 'spatial_index.dart';

/// Viewport state for the atlas view.
///
/// Handles world ↔ screen coordinate transforms.
class AtlasViewport {
  /// Center point in world coordinates.
  final Offset center;

  /// Zoom level (1.0 = normal, 2.0 = 2x zoom).
  final double zoom;

  /// Screen size in pixels.
  final Size screenSize;

  const AtlasViewport({
    required this.center,
    required this.zoom,
    required this.screenSize,
  });

  static const minZoom = 0.1;
  static const maxZoom = 5.0;

  /// Default viewport centered at origin.
  factory AtlasViewport.initial(Size screenSize) {
    return AtlasViewport(
      center: Offset.zero,
      screenSize: screenSize,
      zoom: 1.0,
    );
  }

  /// Visible bounds in world coordinates.
  Rect get visibleBounds {
    final halfWidth = screenSize.width / (2 * zoom);
    final halfHeight = screenSize.height / (2 * zoom);
    return Rect.fromCenter(
      center: center,
      width: halfWidth * 2,
      height: halfHeight * 2,
    );
  }

  /// Converts world coordinates to screen coordinates.
  Offset worldToScreen(Offset world) {
    final dx = (world.dx - center.dx) * zoom + screenSize.width / 2;
    final dy = (world.dy - center.dy) * zoom + screenSize.height / 2;
    return Offset(dx, dy);
  }

  /// Converts screen coordinates to world coordinates.
  Offset screenToWorld(Offset screen) {
    final dx = (screen.dx - screenSize.width / 2) / zoom + center.dx;
    final dy = (screen.dy - screenSize.height / 2) / zoom + center.dy;
    return Offset(dx, dy);
  }

  /// Returns a new viewport with updated center (panning).
  AtlasViewport pan(Offset delta) {
    // Delta is in screen coordinates, convert to world
    final worldDelta = Offset(delta.dx / zoom, delta.dy / zoom);
    return AtlasViewport(
      center: center - worldDelta,
      zoom: zoom,
      screenSize: screenSize,
    );
  }

  /// Returns a new viewport with updated zoom (pinch zoom).
  AtlasViewport zoomAt(double newZoom, Offset focalPoint) {
    final clampedZoom = newZoom.clamp(minZoom, maxZoom);

    // Zoom towards the focal point
    final worldFocal = screenToWorld(focalPoint);
    final newCenter = center + (worldFocal - center) * (1 - zoom / clampedZoom);

    return AtlasViewport(
      center: newCenter,
      zoom: clampedZoom,
      screenSize: screenSize,
    );
  }

  /// Returns a new viewport centered on a specific world position.
  AtlasViewport centerOn(Offset position, {double? newZoom}) {
    return AtlasViewport(
      center: position,
      zoom: newZoom ?? zoom,
      screenSize: screenSize,
    );
  }

  /// Returns a new viewport with updated screen size.
  AtlasViewport resize(Size newSize) {
    return AtlasViewport(
      center: center,
      zoom: zoom,
      screenSize: newSize,
    );
  }

  /// Checks if a world position is visible in the current viewport.
  bool isVisible(Offset worldPosition, {double margin = 50}) {
    final expanded = visibleBounds.inflate(margin / zoom);
    return expanded.contains(worldPosition);
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AtlasViewport &&
          center == other.center &&
          zoom == other.zoom &&
          screenSize == other.screenSize;

  @override
  int get hashCode => Object.hash(center, zoom, screenSize);
}

/// A node in the atlas representing an entry.
class AtlasNode {
  final String entryId;
  final Offset position;
  final Mood mood;
  final String? title;
  final bool hasPhotos;
  final String? thumbPath;
  final String? clusterId;
  final SymbolType symbolType;
  final String? glyphId;
  final DateTime createdAt;
  final int? bodyLength;

  const AtlasNode({
    required this.entryId,
    required this.position,
    required this.mood,
    this.title,
    required this.hasPhotos,
    this.thumbPath,
    this.clusterId,
    required this.symbolType,
    this.glyphId,
    required this.createdAt,
    this.bodyLength,
  });

  /// Creates an AtlasNode from an Entry.
  factory AtlasNode.fromEntry(Entry entry) {
    final pos = entry.atlasPosition;
    // Get first photo's thumbnail path if available
    String? thumbPath;
    if (entry.photos.isNotEmpty) {
      thumbPath = entry.photos.first.thumbPath;
    }
    return AtlasNode(
      entryId: entry.id,
      position: pos != null ? Offset(pos.x, pos.y) : Offset.zero,
      mood: entry.mood,
      title: entry.title,
      hasPhotos: entry.hasPhotos,
      thumbPath: thumbPath,
      clusterId: pos?.clusterId,
      symbolType: entry.symbol.type,
      glyphId: entry.symbol.glyphId,
      createdAt: entry.createdAt,
      bodyLength: entry.body?.length,
    );
  }

  /// Node radius for rendering and hit testing.
  static const double radius = 24.0;

  /// Returns true if the given world position hits this node.
  bool hitTest(Offset worldPosition) {
    final distance = (worldPosition - position).distance;
    return distance <= radius;
  }

  /// Age factor for visual patina (0 = new, 1 = 1 year old).
  double get ageFactor {
    final ageInDays = DateTime.now().difference(createdAt).inDays;
    return (ageInDays / 365).clamp(0.0, 1.0);
  }

  /// Size multiplier based on content (longer entries = slightly larger).
  double get sizeMultiplier {
    if (hasPhotos) return 1.15;
    if (bodyLength != null && bodyLength! > 500) return 1.1;
    if (bodyLength != null && bodyLength! > 200) return 1.05;
    return 1.0;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AtlasNode &&
          runtimeType == other.runtimeType &&
          entryId == other.entryId &&
          position == other.position &&
          mood == other.mood &&
          title == other.title &&
          hasPhotos == other.hasPhotos &&
          thumbPath == other.thumbPath &&
          clusterId == other.clusterId &&
          symbolType == other.symbolType &&
          glyphId == other.glyphId &&
          createdAt == other.createdAt &&
          bodyLength == other.bodyLength;

  @override
  int get hashCode => Object.hash(
      entryId, position, mood, title, hasPhotos, thumbPath, clusterId, symbolType, glyphId, createdAt, bodyLength);
}

/// Complete atlas state including nodes and viewport.
class AtlasState {
  final List<AtlasNode> nodes;
  final List<Cluster> clusters;
  final AtlasViewport viewport;
  final String? selectedNodeId;
  final String? hoveredNodeId;
  final SpatialIndex? _spatialIndex;

  /// Whether the atlas is still loading data.
  final bool isLoading;

  /// Whether the atlas needs rebuild due to algorithm version change.
  final bool needsRebuild;

  AtlasState({
    required this.nodes,
    required this.clusters,
    required this.viewport,
    this.selectedNodeId,
    this.hoveredNodeId,
    SpatialIndex? spatialIndex,
    this.isLoading = false,
    this.needsRebuild = false,
  }) : _spatialIndex = spatialIndex;

  /// Creates an initial loading state.
  factory AtlasState.initial(Size screenSize) {
    return AtlasState(
      nodes: const [],
      clusters: const [],
      viewport: AtlasViewport.initial(screenSize),
      isLoading: true, // Start in loading state
    );
  }

  /// Creates state from a list of entries.
  factory AtlasState.fromEntries(
    List<Entry> entries,
    List<Cluster> clusters,
    Size screenSize,
  ) {
    final nodes = entries.map((e) => AtlasNode.fromEntry(e)).toList();

    // Build spatial index for fast visibility queries
    final spatialIndex = SpatialIndex();
    spatialIndex.build(nodes);

    // Calculate bounds to center viewport
    Offset center = Offset.zero;
    if (nodes.isNotEmpty) {
      double minX = double.infinity, maxX = double.negativeInfinity;
      double minY = double.infinity, maxY = double.negativeInfinity;

      for (final node in nodes) {
        minX = math.min(minX, node.position.dx);
        maxX = math.max(maxX, node.position.dx);
        minY = math.min(minY, node.position.dy);
        maxY = math.max(maxY, node.position.dy);
      }

      center = Offset((minX + maxX) / 2, (minY + maxY) / 2);
    }

    return AtlasState(
      nodes: nodes,
      clusters: clusters,
      viewport: AtlasViewport(
        center: center,
        zoom: 1.0,
        screenSize: screenSize,
      ),
      spatialIndex: spatialIndex,
      isLoading: false, // Data is loaded
    );
  }

  /// Gets visible nodes for the current viewport.
  /// Uses spatial index for O(visible) performance instead of O(all).
  List<AtlasNode> get visibleNodes {
    if (_spatialIndex != null) {
      return _spatialIndex.getVisibleNodes(viewport);
    }
    // Fallback to linear scan
    return nodes.where((node) {
      return viewport.isVisible(node.position, margin: AtlasNode.radius * 2);
    }).toList();
  }

  /// Gets the current level of detail based on zoom.
  LODLevel get lodLevel => LevelOfDetail.levelFor(viewport.zoom);

  /// Gets the selected node if any.
  AtlasNode? get selectedNode {
    if (selectedNodeId == null) return null;
    return nodes.where((n) => n.entryId == selectedNodeId).firstOrNull;
  }

  /// Performs hit testing at a screen position.
  AtlasNode? hitTest(Offset screenPosition) {
    final worldPosition = viewport.screenToWorld(screenPosition);

    // Test nodes in reverse order (top-most first)
    for (final node in nodes.reversed) {
      if (node.hitTest(worldPosition)) {
        return node;
      }
    }
    return null;
  }

  AtlasState copyWith({
    List<AtlasNode>? nodes,
    List<Cluster>? clusters,
    AtlasViewport? viewport,
    String? selectedNodeId,
    String? hoveredNodeId,
    SpatialIndex? spatialIndex,
    bool? isLoading,
    bool? needsRebuild,
  }) {
    // Rebuild spatial index if nodes changed
    var newIndex = spatialIndex ?? _spatialIndex;
    if (nodes != null && nodes != this.nodes) {
      newIndex = SpatialIndex()..build(nodes);
    }

    return AtlasState(
      nodes: nodes ?? this.nodes,
      clusters: clusters ?? this.clusters,
      viewport: viewport ?? this.viewport,
      selectedNodeId: selectedNodeId ?? this.selectedNodeId,
      hoveredNodeId: hoveredNodeId ?? this.hoveredNodeId,
      spatialIndex: newIndex,
      isLoading: isLoading ?? this.isLoading,
      needsRebuild: needsRebuild ?? this.needsRebuild,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! AtlasState) return false;
    if (runtimeType != other.runtimeType) return false;

    // Compare primitive fields first (fast)
    if (isLoading != other.isLoading ||
        needsRebuild != other.needsRebuild ||
        selectedNodeId != other.selectedNodeId ||
        hoveredNodeId != other.hoveredNodeId ||
        viewport != other.viewport) {
      return false;
    }

    // Compare list lengths first
    if (nodes.length != other.nodes.length ||
        clusters.length != other.clusters.length) {
      return false;
    }

    // Compare lists (avoid if identical references)
    if (!identical(nodes, other.nodes)) {
      for (int i = 0; i < nodes.length; i++) {
        if (nodes[i] != other.nodes[i]) return false;
      }
    }

    if (!identical(clusters, other.clusters)) {
      for (int i = 0; i < clusters.length; i++) {
        if (clusters[i] != other.clusters[i]) return false;
      }
    }

    return true;
  }

  @override
  int get hashCode => Object.hash(
      isLoading,
      needsRebuild,
      selectedNodeId,
      hoveredNodeId,
      viewport,
      nodes.length,
      clusters.length);

  /// Clears selection.
  AtlasState clearSelection() {
    return AtlasState(
      nodes: nodes,
      clusters: clusters,
      viewport: viewport,
      selectedNodeId: null,
      hoveredNodeId: hoveredNodeId,
    );
  }
}
