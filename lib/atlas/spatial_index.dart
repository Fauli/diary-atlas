import 'dart:ui';

import 'atlas_state.dart';

/// Simple spatial index using a grid for fast visibility queries.
///
/// Divides the world into cells and tracks which nodes are in each cell.
/// This allows O(visible cells) lookup instead of O(all nodes) for visibility.
class SpatialIndex {
  final double cellSize;
  final Map<_CellKey, List<AtlasNode>> _grid = {};

  SpatialIndex({this.cellSize = 200.0});

  /// Builds the index from a list of nodes.
  void build(List<AtlasNode> nodes) {
    _grid.clear();
    for (final node in nodes) {
      final key = _cellKey(node.position);
      _grid.putIfAbsent(key, () => []).add(node);
    }
  }

  /// Gets nodes visible in the given viewport.
  List<AtlasNode> getVisibleNodes(AtlasViewport viewport) {
    final bounds = viewport.visibleBounds;
    final margin = AtlasNode.radius * 2 / viewport.zoom;

    final minX = ((bounds.left - margin) / cellSize).floor();
    final maxX = ((bounds.right + margin) / cellSize).ceil();
    final minY = ((bounds.top - margin) / cellSize).floor();
    final maxY = ((bounds.bottom + margin) / cellSize).ceil();

    final result = <AtlasNode>[];
    for (var cx = minX; cx <= maxX; cx++) {
      for (var cy = minY; cy <= maxY; cy++) {
        final key = _CellKey(cx, cy);
        final cellNodes = _grid[key];
        if (cellNodes != null) {
          result.addAll(cellNodes);
        }
      }
    }

    return result;
  }

  /// Gets nodes within a radius of a point.
  List<AtlasNode> getNodesNear(Offset point, double radius) {
    final minX = ((point.dx - radius) / cellSize).floor();
    final maxX = ((point.dx + radius) / cellSize).ceil();
    final minY = ((point.dy - radius) / cellSize).floor();
    final maxY = ((point.dy + radius) / cellSize).ceil();

    final result = <AtlasNode>[];
    final radiusSquared = radius * radius;

    for (var cx = minX; cx <= maxX; cx++) {
      for (var cy = minY; cy <= maxY; cy++) {
        final key = _CellKey(cx, cy);
        final cellNodes = _grid[key];
        if (cellNodes != null) {
          for (final node in cellNodes) {
            final dx = node.position.dx - point.dx;
            final dy = node.position.dy - point.dy;
            if (dx * dx + dy * dy <= radiusSquared) {
              result.add(node);
            }
          }
        }
      }
    }

    return result;
  }

  _CellKey _cellKey(Offset position) {
    return _CellKey(
      (position.dx / cellSize).floor(),
      (position.dy / cellSize).floor(),
    );
  }
}

class _CellKey {
  final int x;
  final int y;

  _CellKey(this.x, this.y);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is _CellKey && x == other.x && y == other.y;

  @override
  int get hashCode => Object.hash(x, y);
}

/// Level of detail settings for rendering at different zoom levels.
class LevelOfDetail {
  /// Minimum zoom at which to show full detail (emoji, photo indicator).
  static const double fullDetail = 0.4;

  /// Minimum zoom at which to show simplified nodes (just colored circles).
  static const double simplified = 0.15;

  /// Below this zoom, nodes are rendered as tiny dots.
  static const double dots = 0.05;

  /// Gets the LOD level for a zoom value.
  static LODLevel levelFor(double zoom) {
    if (zoom >= fullDetail) return LODLevel.full;
    if (zoom >= simplified) return LODLevel.simplified;
    if (zoom >= dots) return LODLevel.dots;
    return LODLevel.hidden;
  }
}

enum LODLevel {
  /// Full detail: emoji, border, halo, photo indicator.
  full,

  /// Simplified: colored circle with border.
  simplified,

  /// Dots: tiny colored circles.
  dots,

  /// Hidden: don't render.
  hidden,
}
