import 'dart:math' as math;
import 'dart:ui';

import 'atlas_state.dart';

/// Computes and renders cluster region boundaries.
///
/// Creates soft, organic "island" shapes around clusters of nodes
/// that feel natural and blob-like rather than geometric.
class RegionComputer {
  RegionComputer._();

  /// Padding around nodes to create softer boundaries.
  static const double regionPadding = 50.0;

  /// Corner radius for smoothing the region shape.
  static const double cornerRadius = 60.0;

  /// Computes an organic blob region path for a set of nodes.
  ///
  /// Returns null if nodes are empty.
  static Path? computeRegionPath(List<AtlasNode> nodes) {
    if (nodes.isEmpty) return null;

    if (nodes.length == 1) {
      return _createSingleNodeIsland(nodes[0]);
    }

    if (nodes.length == 2) {
      return _createTwoNodeCapsule(nodes[0], nodes[1]);
    }

    // For 3+ nodes, create organic blob path
    return _createBlobPath(nodes);
  }

  /// Creates a soft circular island for a single node.
  static Path _createSingleNodeIsland(AtlasNode node) {
    final radius = AtlasNode.radius * 2.5 + regionPadding;
    return Path()
      ..addOval(Rect.fromCircle(center: node.position, radius: radius));
  }

  /// Creates a smooth capsule/stadium shape between two nodes.
  static Path _createTwoNodeCapsule(AtlasNode n1, AtlasNode n2) {
    final p1 = n1.position;
    final p2 = n2.position;
    final radius = AtlasNode.radius * 2.0 + regionPadding;

    final dx = p2.dx - p1.dx;
    final dy = p2.dy - p1.dy;
    final length = math.sqrt(dx * dx + dy * dy);

    if (length < 0.001) {
      return _createSingleNodeIsland(n1);
    }

    // Perpendicular direction
    final perpX = -dy / length * radius;
    final perpY = dx / length * radius;

    final path = Path();

    // Start at p1, go around with smooth curves
    path.moveTo(p1.dx + perpX, p1.dy + perpY);

    // Smooth arc around p2
    path.arcToPoint(
      Offset(p2.dx + perpX, p2.dy + perpY),
      radius: Radius.circular(radius * 0.5),
      clockwise: false,
    );
    path.arcToPoint(
      Offset(p2.dx - perpX, p2.dy - perpY),
      radius: Radius.circular(radius),
      clockwise: false,
    );

    // Line back to p1
    path.arcToPoint(
      Offset(p1.dx - perpX, p1.dy - perpY),
      radius: Radius.circular(radius * 0.5),
      clockwise: false,
    );

    // Arc around p1
    path.arcToPoint(
      Offset(p1.dx + perpX, p1.dy + perpY),
      radius: Radius.circular(radius),
      clockwise: false,
    );

    path.close();
    return path;
  }

  /// Creates an organic blob path for 3+ nodes.
  static Path _createBlobPath(List<AtlasNode> nodes) {
    // Get positions
    final points = nodes.map((n) => n.position).toList();

    // Compute convex hull as base shape
    final hull = _convexHull(points);
    if (hull.length < 3) {
      // Fallback: create path around first node
      return _createSingleNodeIsland(nodes.first);
    }

    // Expand hull with generous padding for organic feel
    final padding = AtlasNode.radius * 2.5 + regionPadding;
    final expanded = _expandPolygon(hull, padding);

    // Create super smooth organic path
    return _createSuperSmoothPath(expanded);
  }

  /// Computes the convex hull of a set of points using Graham scan.
  static List<Offset> _convexHull(List<Offset> points) {
    if (points.length < 3) return List.from(points);

    // Make a copy to avoid modifying original
    final pts = List<Offset>.from(points);

    // Find the bottom-most point (or left-most if tie)
    var minIdx = 0;
    for (var i = 1; i < pts.length; i++) {
      if (pts[i].dy < pts[minIdx].dy ||
          (pts[i].dy == pts[minIdx].dy && pts[i].dx < pts[minIdx].dx)) {
        minIdx = i;
      }
    }

    // Swap to put min point first
    final temp = pts[0];
    pts[0] = pts[minIdx];
    pts[minIdx] = temp;

    final pivot = pts[0];

    // Sort by polar angle with respect to pivot
    final sorted = pts.sublist(1)
      ..sort((a, b) {
        final angleA = math.atan2(a.dy - pivot.dy, a.dx - pivot.dx);
        final angleB = math.atan2(b.dy - pivot.dy, b.dx - pivot.dx);
        if (angleA != angleB) return angleA.compareTo(angleB);
        // If same angle, closer point first
        final distA = (a - pivot).distanceSquared;
        final distB = (b - pivot).distanceSquared;
        return distA.compareTo(distB);
      });

    // Build hull
    final hull = <Offset>[pivot];
    for (final point in sorted) {
      while (hull.length > 1 && _cross(hull[hull.length - 2], hull.last, point) <= 0) {
        hull.removeLast();
      }
      hull.add(point);
    }

    return hull;
  }

  /// Cross product of vectors (o->a) and (o->b).
  static double _cross(Offset o, Offset a, Offset b) {
    return (a.dx - o.dx) * (b.dy - o.dy) - (a.dy - o.dy) * (b.dx - o.dx);
  }

  /// Expands a polygon outward by a given distance.
  static List<Offset> _expandPolygon(List<Offset> polygon, double distance) {
    if (polygon.length < 3) return polygon;

    final expanded = <Offset>[];
    final n = polygon.length;

    for (var i = 0; i < n; i++) {
      final prev = polygon[(i - 1 + n) % n];
      final curr = polygon[i];
      final next = polygon[(i + 1) % n];

      // Compute outward normal at this vertex
      final normal = _vertexNormal(prev, curr, next);
      expanded.add(Offset(
        curr.dx + normal.dx * distance,
        curr.dy + normal.dy * distance,
      ));
    }

    return expanded;
  }

  /// Computes the outward normal at a vertex.
  static Offset _vertexNormal(Offset prev, Offset curr, Offset next) {
    // Edge normals
    final e1 = curr - prev;
    final e2 = next - curr;

    final n1 = Offset(-e1.dy, e1.dx);
    final n2 = Offset(-e2.dy, e2.dx);

    // Normalize
    final len1 = n1.distance;
    final len2 = n2.distance;

    if (len1 < 0.001 || len2 < 0.001) {
      return Offset.zero;
    }

    final norm1 = n1 / len1;
    final norm2 = n2 / len2;

    // Average the normals
    var avg = (norm1 + norm2) / 2;
    final avgLen = avg.distance;
    if (avgLen < 0.001) {
      return norm1;
    }

    return avg / avgLen;
  }

  /// Creates a super smooth organic path with extra-large bezier curves.
  /// Uses cubic beziers for maximum smoothness.
  static Path _createSuperSmoothPath(List<Offset> points) {
    if (points.length < 3) {
      return Path()..addPolygon(points, true);
    }

    final path = Path();
    final n = points.length;

    // Use cubic beziers for organic, flowing curves
    for (int i = 0; i < n; i++) {
      final p0 = points[(i - 1 + n) % n];
      final p1 = points[i];
      final p2 = points[(i + 1) % n];

      // Midpoints for smooth connections
      final mid1 = Offset.lerp(p0, p1, 0.5)!;
      final mid2 = Offset.lerp(p1, p2, 0.5)!;

      if (i == 0) {
        path.moveTo(mid1.dx, mid1.dy);
      }

      // Control points for smooth Catmull-Rom-like curve
      final ctrl1 = Offset.lerp(mid1, p1, 0.7)!;
      final ctrl2 = Offset.lerp(p1, mid2, 0.3)!;

      // Cubic bezier through corner with smooth tangents
      path.cubicTo(
        ctrl1.dx, ctrl1.dy,
        ctrl2.dx, ctrl2.dy,
        mid2.dx, mid2.dy,
      );
    }

    path.close();
    return path;
  }
}

/// Represents a rendered region with its path and color data.
class AtlasRegion {
  final String clusterId;
  final String? label;
  final Path path;
  final double averageValence;
  final double averageArousal;
  final int nodeCount;

  const AtlasRegion({
    required this.clusterId,
    this.label,
    required this.path,
    required this.averageValence,
    required this.averageArousal,
    required this.nodeCount,
  });

  /// Creates a region from a cluster's nodes.
  static AtlasRegion? fromNodes(
    String clusterId,
    List<AtlasNode> nodes, {
    String? label,
  }) {
    final path = RegionComputer.computeRegionPath(nodes);
    if (path == null) return null;

    // Compute average mood
    double sumValence = 0;
    double sumArousal = 0;
    for (final node in nodes) {
      sumValence += node.mood.valence;
      sumArousal += node.mood.arousal;
    }

    return AtlasRegion(
      clusterId: clusterId,
      label: label,
      path: path,
      averageValence: nodes.isEmpty ? 0 : sumValence / nodes.length,
      averageArousal: nodes.isEmpty ? 0 : sumArousal / nodes.length,
      nodeCount: nodes.length,
    );
  }
}
