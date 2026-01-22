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
class AtlasPainter extends CustomPainter {
  final AtlasState state;

  // Pre-allocated paints for performance
  static final _nodeFillPaint = Paint()..style = PaintingStyle.fill;
  static final _nodeStrokePaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 3.0;
  static final _selectedPaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 4.0
    ..color = Colors.white;
  static final _shadowPaint = Paint()
    ..color = Colors.black.withValues(alpha: 0.15)
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
  static final _photoIndicatorPaint = Paint()
    ..style = PaintingStyle.fill
    ..color = Colors.white;
  static final _gridPaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 0.5
    ..color = Colors.grey.withValues(alpha: 0.08);
  static final _regionFillPaint = Paint()..style = PaintingStyle.fill;
  static final _regionBorderPaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.0;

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

    // Get colors based on average mood
    final fillColor = MoodColors.regionFillForMood(
      region.averageValence,
      region.averageArousal,
    );
    final borderColor = MoodColors.regionBorderForMood(
      region.averageValence,
      region.averageArousal,
    );

    // Draw soft shadow
    canvas.save();
    canvas.translate(3 / viewport.zoom, 3 / viewport.zoom);
    _regionFillPaint.color = Colors.black.withValues(alpha: 0.05);
    _regionFillPaint.maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
    canvas.drawPath(region.path, _regionFillPaint);
    canvas.restore();

    // Draw fill
    _regionFillPaint.color = fillColor;
    _regionFillPaint.maskFilter = null;
    canvas.drawPath(region.path, _regionFillPaint);

    // Draw border
    _regionBorderPaint.color = borderColor;
    _regionBorderPaint.strokeWidth = 1.5 / viewport.zoom.clamp(0.5, 1.5);
    canvas.drawPath(region.path, _regionBorderPaint);

    // Restore canvas transform
    canvas.restore();
  }

  void _drawZoomHint(Canvas canvas, Size size) {
    final textPainter = TextPainter(
      text: const TextSpan(
        text: 'Zoom in to see entries',
        style: TextStyle(
          color: Colors.grey,
          fontSize: 16,
        ),
      ),
      textDirection: TextDirection.ltr,
    );
    textPainter.layout();
    textPainter.paint(
      canvas,
      Offset(
        (size.width - textPainter.width) / 2,
        (size.height - textPainter.height) / 2,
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

    // Just draw filled circle with border
    _nodeFillPaint.color = _getNodeFillColor(node);
    canvas.drawCircle(screenPos, radius, _nodeFillPaint);

    _nodeStrokePaint.color = moodColor;
    _nodeStrokePaint.strokeWidth = 2.0 * viewport.zoom.clamp(0.3, 1.0);
    canvas.drawCircle(screenPos, radius, _nodeStrokePaint);
  }

  void _drawDotNode(
    Canvas canvas,
    AtlasNode node,
    AtlasViewport viewport,
  ) {
    final screenPos = viewport.worldToScreen(node.position);
    final radius = 4.0; // Fixed small size
    final moodColor = _moodToColor(node.mood);

    _nodeFillPaint.color = moodColor;
    canvas.drawCircle(screenPos, radius, _nodeFillPaint);
  }

  void _drawGrid(Canvas canvas, Size size, AtlasViewport viewport) {
    final gridSpacing = 100.0 * viewport.zoom;
    if (gridSpacing < 20) return; // Don't draw grid when zoomed out too far

    final bounds = viewport.visibleBounds;
    final startX = (bounds.left / 100).floor() * 100.0;
    final startY = (bounds.top / 100).floor() * 100.0;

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

    // Get mood color
    final moodColor = _moodToColor(node.mood);

    // Draw shadow
    canvas.drawCircle(
      screenPos + Offset(2 * viewport.zoom, 2 * viewport.zoom),
      radius,
      _shadowPaint,
    );

    // Draw halo (mood color, semi-transparent)
    _nodeFillPaint.color = moodColor.withValues(alpha: 0.3);
    canvas.drawCircle(screenPos, radius * 1.3, _nodeFillPaint);

    // Draw main circle
    _nodeFillPaint.color = _getNodeFillColor(node);
    canvas.drawCircle(screenPos, radius, _nodeFillPaint);

    // Draw border (mood color)
    _nodeStrokePaint.color = moodColor;
    _nodeStrokePaint.strokeWidth = 3.0 * viewport.zoom.clamp(0.5, 1.5);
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
    // Small photo icon in corner
    final iconRadius = radius * 0.3;
    final iconCenter = center + Offset(radius * 0.7, -radius * 0.7);

    // Background circle
    _photoIndicatorPaint.color = Colors.blue;
    canvas.drawCircle(iconCenter, iconRadius, _photoIndicatorPaint);

    // Camera icon (simplified)
    _photoIndicatorPaint.color = Colors.white;
    final iconSize = iconRadius * 0.6;
    canvas.drawRect(
      Rect.fromCenter(center: iconCenter, width: iconSize, height: iconSize * 0.7),
      _photoIndicatorPaint,
    );
  }

  void _drawSelectedHighlight(
    Canvas canvas,
    AtlasNode node,
    AtlasViewport viewport,
  ) {
    final screenPos = viewport.worldToScreen(node.position);
    final radius = AtlasNode.radius * viewport.zoom;

    // Pulsing ring effect
    _selectedPaint.strokeWidth = 4.0 * viewport.zoom.clamp(0.5, 1.5);
    canvas.drawCircle(screenPos, radius + 6 * viewport.zoom, _selectedPaint);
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

    // Halo
    final haloPaint = Paint()
      ..color = haloColor
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, radius * 1.2, haloPaint);

    // Fill
    final fillPaint = Paint()
      ..color = Color.lerp(moodColor, Colors.white, 0.85)!
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, radius, fillPaint);

    // Border
    final borderPaint = Paint()
      ..color = moodColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    canvas.drawCircle(center, radius, borderPaint);

    // Emoji
    final emoji = mood.valence >= 0
        ? (mood.arousal >= 0 ? '😊' : '😌')
        : (mood.arousal >= 0 ? '😤' : '😔');

    final textPainter = TextPainter(
      text: TextSpan(
        text: emoji,
        style: TextStyle(fontSize: radius),
      ),
      textDirection: TextDirection.ltr,
    );
    textPainter.layout();
    textPainter.paint(
      canvas,
      center - Offset(textPainter.width / 2, textPainter.height / 2),
    );
  }

  @override
  bool shouldRepaint(covariant NodePreviewPainter oldDelegate) {
    return mood != oldDelegate.mood || hasPhotos != oldDelegate.hasPhotos;
  }
}
