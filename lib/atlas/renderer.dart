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
  static final _haloPaint = Paint()
    ..style = PaintingStyle.fill
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12);
  static final _photoIndicatorPaint = Paint()..style = PaintingStyle.fill;
  static final _gridPaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 0.5;
  static final _regionFillPaint = Paint()..style = PaintingStyle.fill;
  static final _regionBorderPaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.5;
  static final _labelBackgroundPaint = Paint()
    ..style = PaintingStyle.fill
    ..color = Colors.white.withValues(alpha: 0.85);
  static final _labelShadowPaint = Paint()
    ..style = PaintingStyle.fill
    ..color = Colors.black.withValues(alpha: 0.08)
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);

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

    // Draw each cluster region
    for (final entry in clusterNodes.entries) {
      final nodes = entry.value;
      if (nodes.length < 2) continue; // Need at least 2 nodes for a region

      final region = AtlasRegion.fromNodes(entry.key, nodes);
      if (region == null) continue;

      _drawRegion(canvas, region, viewport);
    }
  }

  void _drawRegion(Canvas canvas, AtlasRegion region, AtlasViewport viewport) {
    // Transform the path to screen coordinates using canvas transform
    canvas.save();
    canvas.translate(viewport.screenSize.width / 2, viewport.screenSize.height / 2);
    canvas.scale(viewport.zoom, viewport.zoom);
    canvas.translate(-viewport.center.dx, -viewport.center.dy);

    // Get colors based on average mood with enhanced saturation
    final fillColor = MoodColors.regionFillForMood(
      region.averageValence,
      region.averageArousal,
    );
    final borderColor = MoodColors.regionBorderForMood(
      region.averageValence,
      region.averageArousal,
    );

    // Draw soft shadow for depth
    canvas.save();
    canvas.translate(4 / viewport.zoom, 4 / viewport.zoom);
    _regionFillPaint.color = Colors.black.withValues(alpha: 0.04);
    _regionFillPaint.maskFilter = const MaskFilter.blur(BlurStyle.normal, 12);
    canvas.drawPath(region.path, _regionFillPaint);
    canvas.restore();

    // Draw fill with subtle gradient effect
    _regionFillPaint.color = fillColor;
    _regionFillPaint.maskFilter = null;
    canvas.drawPath(region.path, _regionFillPaint);

    // Draw inner glow for softer edges
    _regionFillPaint.color = fillColor.withValues(alpha: 0.3);
    _regionFillPaint.maskFilter = const MaskFilter.blur(BlurStyle.inner, 6);
    canvas.drawPath(region.path, _regionFillPaint);
    _regionFillPaint.maskFilter = null;

    // Draw subtle dashed border
    _regionBorderPaint.color = borderColor.withValues(alpha: 0.35);
    _regionBorderPaint.strokeWidth = 1.2 / viewport.zoom.clamp(0.6, 1.4);
    canvas.drawPath(region.path, _regionBorderPaint);

    // Restore canvas transform
    canvas.restore();

    // Draw cluster label if zoomed in enough
    if (viewport.zoom >= 0.6 && region.nodeCount >= 3) {
      _drawClusterLabel(canvas, region, viewport);
    }
  }

  void _drawClusterLabel(Canvas canvas, AtlasRegion region, AtlasViewport viewport) {
    // Calculate region center from path bounds
    final bounds = region.path.getBounds();
    final worldCenter = Offset(
      bounds.center.dx,
      bounds.top - 15, // Position above the region
    );
    final screenPos = viewport.worldToScreen(worldCenter);

    // Generate a label based on node count and mood
    final label = _getClusterLabel(region);
    if (label.isEmpty) return;

    final textPainter = TextPainter(
      text: TextSpan(
        text: label,
        style: TextStyle(
          color: Colors.grey[700],
          fontSize: 11 * viewport.zoom.clamp(0.8, 1.2),
          fontWeight: FontWeight.w500,
          letterSpacing: 0.3,
        ),
      ),
      textDirection: TextDirection.ltr,
    );
    textPainter.layout();

    // Draw background pill
    final padding = EdgeInsets.symmetric(horizontal: 8, vertical: 4);
    final bgRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: screenPos,
        width: textPainter.width + padding.horizontal,
        height: textPainter.height + padding.vertical,
      ),
      const Radius.circular(10),
    );

    // Shadow
    canvas.drawRRect(
      bgRect.shift(const Offset(1, 2)),
      _labelShadowPaint,
    );

    // Background
    canvas.drawRRect(bgRect, _labelBackgroundPaint);

    // Text
    textPainter.paint(
      canvas,
      screenPos - Offset(textPainter.width / 2, textPainter.height / 2),
    );
  }

  String _getClusterLabel(AtlasRegion region) {
    // Generate descriptive label based on mood quadrant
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
    final moodColor = _moodToColor(node.mood);

    // Draw subtle shadow
    _shadowPaint.color = Colors.black.withValues(alpha: 0.08);
    canvas.drawCircle(
      screenPos + Offset(2 * viewport.zoom, 2 * viewport.zoom),
      radius,
      _shadowPaint,
    );

    // Draw filled circle with lighter fill
    _nodeFillPaint.color = _getNodeFillColor(node);
    canvas.drawCircle(screenPos, radius, _nodeFillPaint);

    // Draw border
    _nodeStrokePaint.color = moodColor;
    _nodeStrokePaint.strokeWidth = 2.0 * viewport.zoom.clamp(0.4, 1.0);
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
    final gridSpacing = 100.0 * viewport.zoom;
    if (gridSpacing < 20) return; // Don't draw grid when zoomed out too far

    final bounds = viewport.visibleBounds;
    final startX = (bounds.left / 100).floor() * 100.0;
    final startY = (bounds.top / 100).floor() * 100.0;

    // Fade grid based on zoom level for softer appearance
    final gridOpacity = (viewport.zoom * 0.08).clamp(0.02, 0.06);
    _gridPaint.color = Colors.blueGrey.withValues(alpha: gridOpacity);

    // Vertical lines
    for (double x = startX; x <= bounds.right; x += 100) {
      final screenStart = viewport.worldToScreen(Offset(x, bounds.top));
      final screenEnd = viewport.worldToScreen(Offset(x, bounds.bottom));
      canvas.drawLine(screenStart, screenEnd, _gridPaint);
    }

    // Horizontal lines
    for (double y = startY; y <= bounds.bottom; y += 100) {
      final screenStart = viewport.worldToScreen(Offset(bounds.left, y));
      final screenEnd = viewport.worldToScreen(Offset(bounds.right, y));
      canvas.drawLine(screenStart, screenEnd, _gridPaint);
    }
  }

  void _drawNode(Canvas canvas, AtlasNode node, AtlasViewport viewport) {
    final screenPos = viewport.worldToScreen(node.position);
    final radius = AtlasNode.radius * viewport.zoom;

    // Skip if too small to see
    if (radius < 2) return;

    // Get mood color from palette
    final moodColor = _moodToColor(node.mood);
    final haloColor = MoodColors.haloForMood(node.mood.valence, node.mood.arousal);

    // Draw soft shadow
    canvas.drawCircle(
      screenPos + Offset(3 * viewport.zoom, 3 * viewport.zoom),
      radius * 1.1,
      _shadowPaint,
    );

    // Draw soft halo with blur
    _haloPaint.color = haloColor.withValues(alpha: 0.35);
    canvas.drawCircle(screenPos, radius * 1.4, _haloPaint);

    // Draw main circle with subtle gradient effect
    final fillColor = _getNodeFillColor(node);
    _nodeFillPaint.color = fillColor;
    canvas.drawCircle(screenPos, radius, _nodeFillPaint);

    // Draw inner highlight for depth
    _nodeFillPaint.color = Colors.white.withValues(alpha: 0.4);
    canvas.drawCircle(
      screenPos - Offset(radius * 0.2, radius * 0.2),
      radius * 0.3,
      _nodeFillPaint,
    );

    // Draw border (mood color, slightly darker)
    final borderColor = HSLColor.fromColor(moodColor)
        .withLightness((HSLColor.fromColor(moodColor).lightness - 0.1).clamp(0.0, 1.0))
        .toColor();
    _nodeStrokePaint.color = borderColor;
    _nodeStrokePaint.strokeWidth = 2.5 * viewport.zoom.clamp(0.6, 1.2);
    canvas.drawCircle(screenPos, radius, _nodeStrokePaint);

    // Draw symbol/emoji in center
    if (viewport.zoom > 0.4) {
      _drawNodeSymbol(canvas, screenPos, radius, node);
    }

    // Draw photo indicator
    if (node.hasPhotos && viewport.zoom > 0.3) {
      _drawPhotoIndicator(canvas, screenPos, radius, viewport);
    }
  }

  Color _getNodeFillColor(AtlasNode node) {
    // Light background that complements the mood color
    final moodColor = _moodToColor(node.mood);
    return Color.lerp(moodColor, Colors.white, 0.85)!;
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

  void _drawPhotoIndicator(
    Canvas canvas,
    Offset center,
    double radius,
    AtlasViewport viewport,
  ) {
    // Small photo badge in corner
    final badgeRadius = radius * 0.28;
    final badgeCenter = center + Offset(radius * 0.7, -radius * 0.7);

    // Shadow
    _photoIndicatorPaint.color = Colors.black.withValues(alpha: 0.2);
    canvas.drawCircle(badgeCenter + const Offset(1, 1), badgeRadius, _photoIndicatorPaint);

    // Background circle with gradient-like appearance
    _photoIndicatorPaint.color = const Color(0xFF5C9CE5); // Soft blue
    canvas.drawCircle(badgeCenter, badgeRadius, _photoIndicatorPaint);

    // Inner highlight
    _photoIndicatorPaint.color = Colors.white.withValues(alpha: 0.3);
    canvas.drawCircle(
      badgeCenter - Offset(badgeRadius * 0.2, badgeRadius * 0.2),
      badgeRadius * 0.4,
      _photoIndicatorPaint,
    );

    // Camera icon (simplified as small dot)
    _photoIndicatorPaint.color = Colors.white;
    canvas.drawCircle(badgeCenter, badgeRadius * 0.35, _photoIndicatorPaint);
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
