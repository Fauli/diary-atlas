import 'dart:math' as math;
import 'dart:ui';

import 'atlas_state.dart';

/// Computes and renders cluster region boundaries.
///
/// Creates soft "island" shapes around clusters of nodes.
class RegionComputer {
  RegionComputer._();

  /// Padding around the convex hull to create softer boundaries.
  static const double regionPadding = 40.0;

  /// Corner radius for smoothing the region shape.
  static const double cornerRadius = 30.0;

  /// Computes a smooth region path for a set of nodes.
  ///
  /// Returns null if there are fewer than 3 nodes (can't form a region).
  static Path? computeRegionPath(List<AtlasNode> nodes) {
    if (nodes.length < 3) {
      // For 1-2 nodes, create a simple circle/ellipse
      if (nodes.isEmpty) return null;

      if (nodes.length == 1) {
        return _createCirclePath(nodes[0].position, regionPadding + AtlasNode.radius);
      }

      // Two nodes: create an ellipse/capsule shape
      return _createCapsulePath(nodes[0].position, nodes[1].position, regionPadding + AtlasNode.radius);
    }

    // Get positions
    final points = nodes.map((n) => n.position).toList();

    // Compute convex hull
    final hull = _convexHull(points);
    if (hull.length < 3) return null;

    // Expand hull outward by padding
    final expanded = _expandPolygon(hull, regionPadding + AtlasNode.radius);

    // Create smooth path with rounded corners
    return _createSmoothPath(expanded);
  }

  /// Creates a circular path.
  static Path _createCirclePath(Offset center, double radius) {
    return Path()
      ..addOval(Rect.fromCircle(center: center, radius: radius));
  }

  /// Creates a capsule/stadium shape between two points.
  static Path _createCapsulePath(Offset p1, Offset p2, double radius) {
    final dx = p2.dx - p1.dx;
    final dy = p2.dy - p1.dy;
    final length = math.sqrt(dx * dx + dy * dy);

    if (length < 0.001) {
      return _createCirclePath(p1, radius);
    }

    // Perpendicular direction
    final perpX = -dy / length * radius;
    final perpY = dx / length * radius;

    final path = Path();

    // Start at p1, go around
    path.moveTo(p1.dx + perpX, p1.dy + perpY);

    // Arc around p2
    path.arcToPoint(
      Offset(p2.dx + perpX, p2.dy + perpY),
      radius: Radius.circular(radius),
      clockwise: false,
    );
    path.arcToPoint(
      Offset(p2.dx - perpX, p2.dy - perpY),
      radius: Radius.circular(radius),
      clockwise: false,
    );

    // Line back to p1
    path.lineTo(p1.dx - perpX, p1.dy - perpY);

    // Arc around p1
    path.arcToPoint(
      Offset(p1.dx + perpX, p1.dy + perpY),
      radius: Radius.circular(radius),
      clockwise: false,
    );

    path.close();
    return path;
  }

  /// Computes the convex hull of a set of points using Graham scan.
  static List<Offset> _convexHull(List<Offset> points) {
    if (points.length < 3) return points;

    // Find the bottom-most point (or left-most if tie)
    var minIdx = 0;
    for (var i = 1; i < points.length; i++) {
      if (points[i].dy < points[minIdx].dy ||
          (points[i].dy == points[minIdx].dy && points[i].dx < points[minIdx].dx)) {
        minIdx = i;
      }
    }

    // Swap to put min point first
    final temp = points[0];
    points[0] = points[minIdx];
    points[minIdx] = temp;

    final pivot = points[0];

    // Sort by polar angle with respect to pivot
    final sorted = points.sublist(1)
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

  /// Creates a smooth path with rounded corners.
  static Path _createSmoothPath(List<Offset> points) {
    if (points.length < 3) {
      return Path()..addPolygon(points, true);
    }

    final path = Path();
    final n = points.length;

    // Start from the midpoint of the first edge
    final startMid = Offset(
      (points[0].dx + points[1].dx) / 2,
      (points[0].dy + points[1].dy) / 2,
    );
    path.moveTo(startMid.dx, startMid.dy);

    for (var i = 1; i <= n; i++) {
      final curr = points[i % n];
      final next = points[(i + 1) % n];

      // Midpoint of next edge
      final midNext = Offset(
        (curr.dx + next.dx) / 2,
        (curr.dy + next.dy) / 2,
      );

      // Quadratic bezier through the corner
      path.quadraticBezierTo(
        curr.dx,
        curr.dy,
        midNext.dx,
        midNext.dy,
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
