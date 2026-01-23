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
/// - Beautiful, calm visual design with warm colors
/// - Age-based node patina for personality
/// - Light rays for warmth
class AtlasPainter extends CustomPainter {
  final AtlasState state;

  // Cache for cluster label TextPainters (keyed by label + zoom level bucket)
  static final _labelPainterCache = <String, TextPainter>{};
  static const _maxCacheSize = 50;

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
  static final _lightRayPaint = Paint()..style = PaintingStyle.fill;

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

    // Draw subtle grid (empty - clean background)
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

  void _drawLightRays(Canvas canvas, Size size, AtlasViewport viewport) {
    // 3 soft warm rays from top for atmospheric warmth
    for (int i = 0; i < 3; i++) {
      final xBase = size.width * (0.15 + i * 0.35);
      // Slight offset based on viewport for subtle parallax
      final xOffset = xBase - viewport.center.dx * 0.03;

      // Create path for light ray
      final path = Path()
        ..moveTo(xOffset - 40, -20)
        ..lineTo(xOffset + 40, -20)
        ..lineTo(xOffset + 180, size.height + 20)
        ..lineTo(xOffset - 120, size.height + 20)
        ..close();

      // Warm sunlight gradient
      _lightRayPaint.shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          const Color(0xFFFFF8E7).withValues(alpha: 0.06),
          const Color(0xFFFFF8E7).withValues(alpha: 0.02),
          const Color(0xFFFFF8E7).withValues(alpha: 0.0),
        ],
        stops: const [0.0, 0.4, 1.0],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

      canvas.drawPath(path, _lightRayPaint);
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

    // Soft light pool effect - like sunlight filtering through water
    _regionFillPaint.color = const Color(0xFFFFFFFF).withValues(alpha: 0.12);
    _regionFillPaint.maskFilter = const MaskFilter.blur(BlurStyle.normal, 25);
    canvas.drawPath(region.path, _regionFillPaint);

    // Inner brighter area
    _regionFillPaint.color = const Color(0xFFFFFFFF).withValues(alpha: 0.08);
    _regionFillPaint.maskFilter = null;
    canvas.drawPath(region.path, _regionFillPaint);

    // Very subtle border - almost invisible
    _regionBorderPaint.color = const Color(0xFFFFFFFF).withValues(alpha: 0.15);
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

    // Use cached TextPainter for performance
    final textPainter = _getOrCreateLabelPainter(label, viewport.zoom);

    textPainter.paint(
      canvas,
      screenPos - Offset(textPainter.width / 2, textPainter.height / 2),
    );
  }

  /// Gets or creates a cached TextPainter for cluster labels.
  TextPainter _getOrCreateLabelPainter(String label, double zoom) {
    // Bucket zoom levels to reduce cache misses (round to 0.1 increments)
    final zoomBucket = (zoom * 10).round() / 10;
    final cacheKey = '$label@$zoomBucket';

    if (_labelPainterCache.containsKey(cacheKey)) {
      return _labelPainterCache[cacheKey]!;
    }

    // Evict oldest entries if cache is full
    if (_labelPainterCache.length >= _maxCacheSize) {
      final keysToRemove = _labelPainterCache.keys.take(10).toList();
      for (final key in keysToRemove) {
        _labelPainterCache[key]?.dispose();
        _labelPainterCache.remove(key);
      }
    }

    // Create new TextPainter with warm styling
    final textPainter = TextPainter(
      text: TextSpan(
        text: label,
        style: TextStyle(
          color: const Color(0xFFFFFFFF).withValues(alpha: 0.85),
          fontSize: 11 * zoomBucket.clamp(0.9, 1.1),
          fontWeight: FontWeight.w300,
          letterSpacing: 1.5,
          shadows: [
            Shadow(
              color: const Color(0xFF000000).withValues(alpha: 0.3),
              blurRadius: 4,
              offset: const Offset(0, 1),
            ),
            Shadow(
              color: const Color(0xFFFFF8E7).withValues(alpha: 0.4),
              blurRadius: 8,
            ),
          ],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    _labelPainterCache[cacheKey] = textPainter;
    return textPainter;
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
      _nodeFillPaint.color = const Color(0xFF9A8F85).withValues(alpha: opacity);
      canvas.drawCircle(center, 20.0 + (i * 15), _nodeFillPaint);
    }

    // Draw zoom icon (plus in circle) with warm color
    _nodeStrokePaint.color = const Color(0xFF9A8F85).withValues(alpha: 0.4);
    _nodeStrokePaint.strokeWidth = 2;
    canvas.drawCircle(center, 20, _nodeStrokePaint);
    canvas.drawLine(center - const Offset(8, 0), center + const Offset(8, 0), _nodeStrokePaint);
    canvas.drawLine(center - const Offset(0, 8), center + const Offset(0, 8), _nodeStrokePaint);

    // Draw text
    final textPainter = TextPainter(
      text: TextSpan(
        text: 'Pinch to zoom in',
        style: TextStyle(
          color: const Color(0xFF9A8F85).withValues(alpha: 0.6),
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
    final baseRadius = AtlasNode.radius * viewport.zoom;
    final radius = baseRadius * node.sizeMultiplier;

    // Get mood color for cluster identification
    final moodColor = _getMoodGlassColor(node.mood);
    final agedMoodColor = MoodColors.applyPatina(moodColor, node.ageFactor * 0.3);

    // Soft colored glow - identifies the island/cluster
    _shadowPaint.color = agedMoodColor.withValues(alpha: 0.4);
    _shadowPaint.maskFilter = const MaskFilter.blur(BlurStyle.normal, 15);
    canvas.drawCircle(screenPos, radius * 1.4, _shadowPaint);

    // Frosted glass fill with mood tint
    final fillColor = Color.lerp(const Color(0xFFFFFFFF), agedMoodColor, 0.3)!;
    _nodeFillPaint.color = fillColor.withValues(alpha: 0.6);
    canvas.drawCircle(screenPos, radius, _nodeFillPaint);

    // Mood-tinted border
    _nodeStrokePaint.color = agedMoodColor.withValues(alpha: 0.5);
    _nodeStrokePaint.strokeWidth = 1.5 * viewport.zoom.clamp(0.5, 1.0);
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

    // Get mood color for cluster identification - makes islands visible when zoomed out
    final moodColor = _getMoodGlassColor(node.mood);
    final agedMoodColor = MoodColors.applyPatina(moodColor, node.ageFactor * 0.3);

    // Soft colored glow - like colored stars showing island positions
    _nodeFillPaint.color = agedMoodColor.withValues(alpha: 0.4);
    canvas.drawCircle(screenPos, radius * 2.0, _nodeFillPaint);

    // Brighter colored center
    _nodeFillPaint.color = agedMoodColor.withValues(alpha: 0.8);
    canvas.drawCircle(screenPos, radius, _nodeFillPaint);
  }

  void _drawGrid(Canvas canvas, Size size, AtlasViewport viewport) {
    // No grid at all - clean, minimal background
    // The multi-layer parallax background provides visual texture
  }

  void _drawNode(Canvas canvas, AtlasNode node, AtlasViewport viewport) {
    final screenPos = viewport.worldToScreen(node.position);
    final baseRadius = AtlasNode.radius * viewport.zoom;
    // Apply size multiplier for content-based variation
    final radius = baseRadius * node.sizeMultiplier;

    // Skip if too small to see
    if (radius < 2) return;

    // Get mood color and apply age patina
    final baseMoodColor = _getMoodGlassColor(node.mood);
    final moodColor = MoodColors.applyPatina(baseMoodColor, node.ageFactor);

    // Age affects overall warmth and softness
    final ageFactor = node.ageFactor;
    final warmthBoost = ageFactor * 0.15; // Older = warmer glow

    // === GLASSMORPHISM DESIGN ===
    // Memories floating in dreamy water with age-based warmth

    // 1. Outer glow - warmer for older memories
    final glowColor = Color.lerp(
      const Color(0xFFFFFFFF),
      const Color(0xFFFFF8E7), // Warm white
      warmthBoost,
    )!;
    _shadowPaint.color = glowColor.withValues(alpha: 0.3);
    _shadowPaint.maskFilter = const MaskFilter.blur(BlurStyle.normal, 25);
    canvas.drawCircle(screenPos, radius * 1.4, _shadowPaint);

    // 2. Subtle mood-tinted ambient glow
    _shadowPaint.color = moodColor.withValues(alpha: 0.2);
    _shadowPaint.maskFilter = const MaskFilter.blur(BlurStyle.normal, 18);
    canvas.drawCircle(screenPos, radius * 1.2, _shadowPaint);

    // 3. Soft drop shadow for depth
    _shadowPaint.color = const Color(0xFF4A90A4).withValues(alpha: 0.15);
    _shadowPaint.maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
    canvas.drawCircle(
      screenPos + Offset(2 * viewport.zoom, 3 * viewport.zoom),
      radius,
      _shadowPaint,
    );

    // 4. Frosted glass fill - slightly warmer for older memories
    final fillWhite = Color.lerp(
      const Color(0xFFFFFFFF),
      const Color(0xFFFAF6F0), // Antique white
      ageFactor * 0.4,
    )!;
    _nodeFillPaint.color = fillWhite.withValues(alpha: 0.55);
    canvas.drawCircle(screenPos, radius, _nodeFillPaint);

    // 5. Inner highlight for glass depth (top-left)
    _nodeFillPaint.color = const Color(0xFFFFFFFF).withValues(alpha: 0.4);
    canvas.drawCircle(
      screenPos - Offset(radius * 0.3, radius * 0.3),
      radius * 0.4,
      _nodeFillPaint,
    );

    // 6. Mood gradient at center - age patina applied
    _nodeFillPaint.color = moodColor.withValues(alpha: 0.4);
    canvas.drawCircle(screenPos, radius * 0.5, _nodeFillPaint);

    // 7. Delicate glass border - warmer for older memories
    final borderColor = Color.lerp(
      const Color(0xFFFFFFFF),
      const Color(0xFFFFF8E7),
      warmthBoost,
    )!;
    _nodeStrokePaint.color = borderColor.withValues(alpha: 0.6);
    _nodeStrokePaint.strokeWidth = 1.5 * viewport.zoom.clamp(0.7, 1.1);
    canvas.drawCircle(screenPos, radius, _nodeStrokePaint);

    // 8. Tiny sparkle dot (like light reflection on glass)
    if (radius > 10) {
      _nodeFillPaint.color = const Color(0xFFFFFFFF).withValues(alpha: 0.9);
      canvas.drawCircle(
        screenPos - Offset(radius * 0.4, radius * 0.45),
        radius * 0.12,
        _nodeFillPaint,
      );
    }

    // 9. Photo indicator - subtle polaroid hint for nodes with photos
    if (node.hasPhotos && radius > 8) {
      _nodeFillPaint.color = const Color(0xFFE07A5F).withValues(alpha: 0.6);
      canvas.drawCircle(
        screenPos + Offset(radius * 0.6, -radius * 0.6),
        radius * 0.2,
        _nodeFillPaint,
      );
    }
  }

  /// Gets a soft, dreamy mood color for glass effect.
  /// Uses warm palette colors.
  Color _getMoodGlassColor(Mood mood) {
    // Soft, dreamy colors with warm tones
    if (mood.valence >= 0.3) {
      return const Color(0xFFE07A5F); // Terra cotta - joy
    } else if (mood.valence >= 0) {
      return const Color(0xFF81B29A); // Sage - calm positive
    } else if (mood.valence >= -0.3) {
      return const Color(0xFFD4A574); // Gold - neutral/thoughtful
    } else {
      return const Color(0xFFB8A9C9); // Dusty lavender - melancholy
    }
  }

  void _drawSelectedHighlight(
    Canvas canvas,
    AtlasNode node,
    AtlasViewport viewport,
  ) {
    final screenPos = viewport.worldToScreen(node.position);
    final baseRadius = AtlasNode.radius * viewport.zoom;
    final radius = baseRadius * node.sizeMultiplier;

    // Bright outer glow - warm white like the memory is "activated"
    _selectedPaint.color = const Color(0xFFFFF8E7).withValues(alpha: 0.6);
    _selectedPaint.strokeWidth = 4.0 * viewport.zoom.clamp(0.5, 1.2);
    _selectedPaint.maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
    canvas.drawCircle(screenPos, radius + 6 * viewport.zoom, _selectedPaint);

    // Crisp inner ring
    _selectedPaint.color = const Color(0xFFFFFFFF).withValues(alpha: 0.9);
    _selectedPaint.strokeWidth = 2.0 * viewport.zoom.clamp(0.5, 1.2);
    _selectedPaint.maskFilter = null;
    canvas.drawCircle(screenPos, radius + 2 * viewport.zoom, _selectedPaint);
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

    // Mood color using the warm palette system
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

    // Photo indicator with warm color
    if (hasPhotos) {
      final badgeRadius = radius * 0.22;
      final badgeCenter = center + Offset(radius * 0.65, -radius * 0.65);

      // Badge background (terra cotta)
      final badgePaint = Paint()
        ..color = const Color(0xFFE07A5F)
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
