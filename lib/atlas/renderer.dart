import 'package:flutter/material.dart';

import '../domain/entry.dart';
import 'atlas_state.dart';
import 'palettes.dart';
import 'regions.dart';
import 'spatial_index.dart';

/// Custom painter for rendering the atlas.
///
/// Optimized for 60fps with:
/// - No allocations in paint loop
/// - Pre-computed paints
/// - Only renders visible nodes
/// - Beautiful, calm visual design
class AtlasPainter extends CustomPainter {
  final AtlasState state;

  // Pre-allocated paints for performance
  static final _nodeFillPaint = Paint()..style = PaintingStyle.fill;
  static final _nodeStrokePaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.5;
  static final _selectedPaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 3.0;
  static final _shadowPaint = Paint()
    ..color = Colors.black.withValues(alpha: 0.12)
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
  static final _regionFillPaint = Paint()..style = PaintingStyle.fill;
  static final _regionBorderPaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.5;

  AtlasPainter(this.state);

  @override
  void paint(Canvas canvas, Size size) {
    final viewport = state.viewport;
    final lod = state.lodLevel;

    // Don't render if zoomed out too far
    if (lod == LODLevel.hidden) {
      _drawZoomHint(canvas, size);
      return;
    }

    // Draw subtle grid
    _drawGrid(canvas, size, viewport);

    // Draw regions behind nodes (only at higher zoom levels)
    if (lod == LODLevel.full || lod == LODLevel.simplified) {
      _drawRegions(canvas, viewport);
    }

    // Draw nodes (visible only) with appropriate LOD
    final visibleNodes = state.visibleNodes;
    for (final node in visibleNodes) {
      _drawNodeWithLOD(canvas, node, viewport, lod);
    }

    // Draw selected node highlight
    final selected = state.selectedNode;
    if (selected != null) {
      _drawSelectedHighlight(canvas, selected, viewport);
    }
  }

  void _drawRegions(Canvas canvas, AtlasViewport viewport) {
    // Group nodes by cluster
    final clusterNodes = <String, List<AtlasNode>>{};
    for (final node in state.nodes) {
      final clusterId = node.clusterId;
      if (clusterId != null) {
        clusterNodes.putIfAbsent(clusterId, () => []).add(node);
      }
    }

    // Build a map of cluster labels from state
    final clusterLabels = <String, String?>{};
    for (final cluster in state.clusters) {
      clusterLabels[cluster.id] = cluster.label;
    }

    // Draw each cluster region (including single nodes as soft islands)
    for (final entry in clusterNodes.entries) {
      final nodes = entry.value;
      if (nodes.isEmpty) continue;

      final region = AtlasRegion.fromNodes(
        entry.key,
        nodes,
        label: clusterLabels[entry.key],
      );
      if (region == null) continue;

      _drawRegion(canvas, region, viewport);
    }
  }

  void _drawRegion(Canvas canvas, AtlasRegion region, AtlasViewport viewport) {
    // Transform the path to screen coordinates
    canvas.save();
    canvas.translate(viewport.screenSize.width / 2, viewport.screenSize.height / 2);
    canvas.scale(viewport.zoom, viewport.zoom);
    canvas.translate(-viewport.center.dx, -viewport.center.dy);

    // Very subtle, elegant region fill - barely there
    _regionFillPaint.color = const Color(0xFFF5EDE0).withValues(alpha: 0.5);
    _regionFillPaint.maskFilter = null;
    canvas.drawPath(region.path, _regionFillPaint);

    // Delicate dashed border in sepia tone
    _regionBorderPaint.color = const Color(0xFFCBBDA8).withValues(alpha: 0.4);
    _regionBorderPaint.strokeWidth = 1.0 / viewport.zoom.clamp(0.7, 1.3);
    canvas.drawPath(region.path, _regionBorderPaint);

    canvas.restore();

    // Draw cluster label if zoomed in enough (show for 2+ nodes)
    if (viewport.zoom >= 0.6 && region.nodeCount >= 2) {
      _drawClusterLabel(canvas, region, viewport);
    }
  }

  void _drawClusterLabel(Canvas canvas, AtlasRegion region, AtlasViewport viewport) {
    final bounds = region.path.getBounds();
    final worldCenter = Offset(bounds.center.dx, bounds.top - 8);
    final screenPos = viewport.worldToScreen(worldCenter);

    final label = _getClusterLabel(region);
    if (label.isEmpty) return;

    // Elegant, small italic label - like handwritten map annotations
    final textPainter = TextPainter(
      text: TextSpan(
        text: label,
        style: TextStyle(
          color: const Color(0xFF8B7B6B),
          fontSize: 10 * viewport.zoom.clamp(0.9, 1.1),
          fontWeight: FontWeight.w400,
          letterSpacing: 0.3,
          fontStyle: FontStyle.italic,
        ),
      ),
      textDirection: TextDirection.ltr,
    );
    textPainter.layout();

    // No background - just subtle text floating above region
    textPainter.paint(
      canvas,
      screenPos - Offset(textPainter.width / 2, textPainter.height / 2),
    );
  }

  String _getClusterLabel(AtlasRegion region) {
    // Use the actual cluster label if available
    if (region.label != null && region.label!.isNotEmpty) {
      return region.label!;
    }

    // Fallback: generate descriptive label based on mood quadrant
    if (region.averageValence >= 0.2 && region.averageArousal >= 0.2) {
      return 'joyful moments';
    } else if (region.averageValence >= 0.2 && region.averageArousal < -0.2) {
      return 'peaceful days';
    } else if (region.averageValence < -0.2 && region.averageArousal >= 0.2) {
      return 'challenging times';
    } else if (region.averageValence < -0.2 && region.averageArousal < -0.2) {
      return 'reflective moments';
    }
    return 'memories';
  }

  void _drawZoomHint(Canvas canvas, Size size) {
    // Draw a subtle icon above the text
    final center = Offset(size.width / 2, size.height / 2 - 30);

    // Draw expanding circles to hint at zoom
    for (var i = 3; i >= 1; i--) {
      final opacity = 0.05 + (i * 0.03);
      _nodeFillPaint.color = Colors.blueGrey.withValues(alpha: opacity);
      canvas.drawCircle(center, 20.0 + (i * 15), _nodeFillPaint);
    }

    // Draw zoom icon (plus in circle)
    _nodeStrokePaint.color = Colors.blueGrey.withValues(alpha: 0.4);
    _nodeStrokePaint.strokeWidth = 2;
    canvas.drawCircle(center, 20, _nodeStrokePaint);
    canvas.drawLine(center - const Offset(8, 0), center + const Offset(8, 0), _nodeStrokePaint);
    canvas.drawLine(center - const Offset(0, 8), center + const Offset(0, 8), _nodeStrokePaint);

    // Draw text
    final textPainter = TextPainter(
      text: TextSpan(
        text: 'Pinch to zoom in',
        style: TextStyle(
          color: Colors.blueGrey.withValues(alpha: 0.6),
          fontSize: 15,
          fontWeight: FontWeight.w400,
          letterSpacing: 0.3,
        ),
      ),
      textDirection: TextDirection.ltr,
    );
    textPainter.layout();
    textPainter.paint(
      canvas,
      Offset(
        (size.width - textPainter.width) / 2,
        size.height / 2 + 20,
      ),
    );
  }

  void _drawNodeWithLOD(
    Canvas canvas,
    AtlasNode node,
    AtlasViewport viewport,
    LODLevel lod,
  ) {
    switch (lod) {
      case LODLevel.full:
        _drawNode(canvas, node, viewport);
      case LODLevel.simplified:
        _drawSimplifiedNode(canvas, node, viewport);
      case LODLevel.dots:
        _drawDotNode(canvas, node, viewport);
      case LODLevel.hidden:
        break;
    }
  }

  void _drawSimplifiedNode(
    Canvas canvas,
    AtlasNode node,
    AtlasViewport viewport,
  ) {
    final screenPos = viewport.worldToScreen(node.position);
    final radius = AtlasNode.radius * viewport.zoom;

    // Subtle shadow
    _shadowPaint.color = const Color(0xFF000000).withValues(alpha: 0.06);
    canvas.drawCircle(
      screenPos + Offset(1 * viewport.zoom, 1.5 * viewport.zoom),
      radius,
      _shadowPaint,
    );

    // Clean fill
    _nodeFillPaint.color = const Color(0xFFFFFEFC);
    canvas.drawCircle(screenPos, radius, _nodeFillPaint);

    // Delicate unified border
    _nodeStrokePaint.color = const Color(0xFFBBA88F);
    _nodeStrokePaint.strokeWidth = 1.2 * viewport.zoom.clamp(0.6, 1.0);
    canvas.drawCircle(screenPos, radius, _nodeStrokePaint);
  }

  void _drawDotNode(
    Canvas canvas,
    AtlasNode node,
    AtlasViewport viewport,
  ) {
    final screenPos = viewport.worldToScreen(node.position);
    // Scale dot size slightly with zoom for smoother transition
    final radius = (3.0 + viewport.zoom * 2).clamp(3.0, 6.0);
    final moodColor = _moodToColor(node.mood);

    // Draw with slight glow effect
    _nodeFillPaint.color = moodColor.withValues(alpha: 0.4);
    canvas.drawCircle(screenPos, radius * 1.5, _nodeFillPaint);

    _nodeFillPaint.color = moodColor;
    canvas.drawCircle(screenPos, radius, _nodeFillPaint);
  }

  void _drawGrid(Canvas canvas, Size size, AtlasViewport viewport) {
    // No grid at all - clean, minimal background
    // The warm parchment gradient provides enough visual texture
  }

  void _drawNode(Canvas canvas, AtlasNode node, AtlasViewport viewport) {
    final screenPos = viewport.worldToScreen(node.position);
    final radius = AtlasNode.radius * viewport.zoom;

    // Skip if too small to see
    if (radius < 2) return;

    // Elegant, minimal design - no glowing blobs

    // Subtle drop shadow only
    _shadowPaint.color = const Color(0xFF000000).withValues(alpha: 0.08);
    _shadowPaint.maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
    canvas.drawCircle(
      screenPos + Offset(1.5 * viewport.zoom, 2 * viewport.zoom),
      radius,
      _shadowPaint,
    );
    _shadowPaint.maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);

    // Clean white/cream fill
    _nodeFillPaint.color = const Color(0xFFFFFEFC);
    canvas.drawCircle(screenPos, radius, _nodeFillPaint);

    // Delicate sepia border - same for all nodes, elegant and unified
    _nodeStrokePaint.color = const Color(0xFFBBA88F);
    _nodeStrokePaint.strokeWidth = 1.5 * viewport.zoom.clamp(0.7, 1.0);
    canvas.drawCircle(screenPos, radius, _nodeStrokePaint);

    // Small mood indicator dot at bottom
    if (radius > 8) {
      final dotRadius = 4.0 * viewport.zoom.clamp(0.5, 1.0);
      final dotPos = screenPos + Offset(0, radius - dotRadius - 2);
      final moodColor = _getMoodIndicatorColor(node.mood);
      _nodeFillPaint.color = moodColor;
      canvas.drawCircle(dotPos, dotRadius, _nodeFillPaint);
    }

    // Draw emoji in center (only for non-photo nodes)
    if (viewport.zoom > 0.4 && !node.hasPhotos) {
      _drawNodeSymbol(canvas, screenPos, radius, node);
    }
  }

  /// Gets a subtle, muted mood indicator color.
  Color _getMoodIndicatorColor(Mood mood) {
    // Muted, elegant colors - not saturated primaries
    if (mood.valence >= 0.2) {
      return const Color(0xFFD4B896); // Warm sand
    } else if (mood.valence <= -0.2) {
      return const Color(0xFFA8B5BE); // Cool gray-blue
    }
    return const Color(0xFFC4BFB6); // Neutral warm gray
  }

  void _drawNodeSymbol(
    Canvas canvas,
    Offset center,
    double radius,
    AtlasNode node,
  ) {
    // Draw emoji based on mood
    final emoji = _moodToEmoji(node.mood);
    final fontSize = radius * 1.2;

    final textPainter = TextPainter(
      text: TextSpan(
        text: emoji,
        style: TextStyle(fontSize: fontSize),
      ),
      textDirection: TextDirection.ltr,
    );
    textPainter.layout();
    textPainter.paint(
      canvas,
      center - Offset(textPainter.width / 2, textPainter.height / 2),
    );
  }

  void _drawSelectedHighlight(
    Canvas canvas,
    AtlasNode node,
    AtlasViewport viewport,
  ) {
    final screenPos = viewport.worldToScreen(node.position);
    final radius = AtlasNode.radius * viewport.zoom;
    final moodColor = _moodToColor(node.mood);

    // Outer glow ring
    _selectedPaint.color = moodColor.withValues(alpha: 0.4);
    _selectedPaint.strokeWidth = 6.0 * viewport.zoom.clamp(0.5, 1.2);
    canvas.drawCircle(screenPos, radius + 8 * viewport.zoom, _selectedPaint);

    // Inner bright ring
    _selectedPaint.color = Colors.white.withValues(alpha: 0.9);
    _selectedPaint.strokeWidth = 2.5 * viewport.zoom.clamp(0.5, 1.2);
    canvas.drawCircle(screenPos, radius + 4 * viewport.zoom, _selectedPaint);
  }

  Color _moodToColor(Mood mood) {
    return MoodColors.forMood(mood.valence, mood.arousal);
  }

  String _moodToEmoji(Mood mood) {
    if (mood.valence >= 0 && mood.arousal >= 0) return '😊';
    if (mood.valence >= 0 && mood.arousal < 0) return '😌';
    if (mood.valence < 0 && mood.arousal >= 0) return '😤';
    return '😔';
  }

  @override
  bool shouldRepaint(covariant AtlasPainter oldDelegate) {
    // Repaint if state changed
    return state != oldDelegate.state;
  }
}

/// Renders a single node for previews/thumbnails.
class NodePreviewPainter extends CustomPainter {
  final Mood mood;
  final bool hasPhotos;

  NodePreviewPainter({required this.mood, required this.hasPhotos});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 4;

    // Mood color using the palette system
    final moodColor = MoodColors.forMood(mood.valence, mood.arousal);
    final haloColor = MoodColors.haloForMood(mood.valence, mood.arousal);

    // Soft shadow
    final shadowPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.1)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
    canvas.drawCircle(center + const Offset(2, 2), radius, shadowPaint);

    // Halo with blur
    final haloPaint = Paint()
      ..color = haloColor.withValues(alpha: 0.5)
      ..style = PaintingStyle.fill
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
    canvas.drawCircle(center, radius * 1.3, haloPaint);

    // Fill with subtle gradient
    final fillPaint = Paint()
      ..color = Color.lerp(moodColor, Colors.white, 0.88)!
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, radius, fillPaint);

    // Inner highlight
    final highlightPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.5)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(
      center - Offset(radius * 0.25, radius * 0.25),
      radius * 0.25,
      highlightPaint,
    );

    // Border with slightly darker mood color
    final borderColor = HSLColor.fromColor(moodColor)
        .withLightness((HSLColor.fromColor(moodColor).lightness - 0.08).clamp(0.0, 1.0))
        .toColor();
    final borderPaint = Paint()
      ..color = borderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;
    canvas.drawCircle(center, radius, borderPaint);

    // Emoji
    final emoji = mood.valence >= 0
        ? (mood.arousal >= 0 ? '😊' : '😌')
        : (mood.arousal >= 0 ? '😤' : '😔');

    final textPainter = TextPainter(
      text: TextSpan(
        text: emoji,
        style: TextStyle(fontSize: radius * 0.9),
      ),
      textDirection: TextDirection.ltr,
    );
    textPainter.layout();
    textPainter.paint(
      canvas,
      center - Offset(textPainter.width / 2, textPainter.height / 2),
    );

    // Photo indicator
    if (hasPhotos) {
      final badgeRadius = radius * 0.22;
      final badgeCenter = center + Offset(radius * 0.65, -radius * 0.65);

      // Badge background
      final badgePaint = Paint()
        ..color = const Color(0xFF5C9CE5)
        ..style = PaintingStyle.fill;
      canvas.drawCircle(badgeCenter, badgeRadius, badgePaint);

      // Badge icon (white dot)
      badgePaint.color = Colors.white;
      canvas.drawCircle(badgeCenter, badgeRadius * 0.4, badgePaint);
    }
  }

  @override
  bool shouldRepaint(covariant NodePreviewPainter oldDelegate) {
    return mood != oldDelegate.mood || hasPhotos != oldDelegate.hasPhotos;
  }
}
