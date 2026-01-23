import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../constellation/constellation_layout.dart';
import '../../constellation/constellation_state.dart';

/// Paints the constellation of stars and connection lines.
///
/// Stars are rendered with 5 layers:
/// 1. Outer glow - soft mood-colored blur
/// 2. Mid glow - brighter transition
/// 3. Core - white-tinted center
/// 4. Sparkle - tiny bright point offset
/// 5. Photo dot - terra cotta indicator if has photos
class ConstellationPainter extends CustomPainter {
  final ConstellationState state;
  final Size screenSize;
  final double animationPhase;

  ConstellationPainter({
    required this.state,
    required this.screenSize,
    this.animationPhase = 0,
  });

  // Paint objects reused for performance
  static final _linePaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round;

  static final _starPaint = Paint()..style = PaintingStyle.fill;

  static final _textPainter = TextPainter(
    textDirection: TextDirection.ltr,
  );

  // Colors
  static const _lineColor = Color(0xFFFFF8E7);
  static const _photoIndicatorColor = Color(0xFFE07A5F); // Terra cotta

  @override
  void paint(Canvas canvas, Size size) {
    // Draw connection lines first (behind stars)
    _drawConnectionLines(canvas);

    // Draw month markers
    _drawMonthMarkers(canvas);

    // Draw stars
    _drawStars(canvas);
  }

  void _drawConnectionLines(Canvas canvas) {
    if (state.stars.length < 2) return;

    final path = ui.Path();
    bool pathStarted = false;

    for (int i = 0; i < state.stars.length - 1; i++) {
      final current = state.stars[i];
      final next = state.stars[i + 1];

      final currentScreen = state.worldToScreen(current.position, screenSize);
      final nextScreen = state.worldToScreen(next.position, screenSize);

      // Check if we should connect these stars
      if (ConstellationLayout.shouldConnect(current, next)) {
        if (!pathStarted) {
          path.moveTo(currentScreen.dx, currentScreen.dy);
          pathStarted = true;
        }
        path.lineTo(nextScreen.dx, nextScreen.dy);
      } else {
        // Gap too large - start new path segment
        pathStarted = false;
      }
    }

    // Draw the path with dashed effect
    _linePaint
      ..color = _lineColor.withValues(alpha: 0.15)
      ..strokeWidth = 0.8 * state.zoom;

    // Use path effect for dashing
    final dashPath = _createDashedPath(path, 6.0 * state.zoom, 4.0 * state.zoom);
    canvas.drawPath(dashPath, _linePaint);
  }

  ui.Path _createDashedPath(ui.Path source, double dashLength, double gapLength) {
    final dest = ui.Path();
    final metrics = source.computeMetrics();

    for (final metric in metrics) {
      double distance = 0;
      while (distance < metric.length) {
        final start = distance;
        final end = (distance + dashLength).clamp(0, metric.length);
        final segment = metric.extractPath(start, end.toDouble());
        dest.addPath(segment, Offset.zero);
        distance += dashLength + gapLength;
      }
    }

    return dest;
  }

  void _drawMonthMarkers(Canvas canvas) {
    final currentMonth = DateTime.now().month;
    final currentYear = DateTime.now().year;

    for (final marker in state.monthMarkers) {
      final screenPos = state.worldToScreen(marker.position, screenSize);

      // Skip if off-screen (with margin)
      if (screenPos.dx < -50 ||
          screenPos.dx > screenSize.width + 50 ||
          screenPos.dy < -50 ||
          screenPos.dy > screenSize.height + 50) {
        continue;
      }

      // Highlight current month
      final isCurrentMonth =
          state.year == currentYear && marker.month == currentMonth;

      // Draw label
      final textStyle = TextStyle(
        fontFamily: 'DM Sans',
        fontSize: 11 * state.zoom,
        fontWeight: isCurrentMonth ? FontWeight.w600 : FontWeight.w400,
        color: isCurrentMonth
            ? const Color(0xFFFFFFFF)
            : const Color(0xFFFFFFFF).withValues(alpha: 0.5),
      );

      _textPainter.text = TextSpan(text: marker.label, style: textStyle);
      _textPainter.layout();
      _textPainter.paint(
        canvas,
        screenPos - Offset(_textPainter.width / 2, _textPainter.height / 2),
      );

      // Draw entry count below if non-zero
      if (marker.entryCount > 0) {
        final countStyle = TextStyle(
          fontFamily: 'DM Sans',
          fontSize: 9 * state.zoom,
          fontWeight: FontWeight.w400,
          color: const Color(0xFFFFFFFF).withValues(alpha: 0.35),
        );

        _textPainter.text = TextSpan(
          text: '${marker.entryCount}',
          style: countStyle,
        );
        _textPainter.layout();
        _textPainter.paint(
          canvas,
          screenPos +
              Offset(-_textPainter.width / 2, _textPainter.height * 0.6),
        );
      }
    }
  }

  void _drawStars(Canvas canvas) {
    for (final star in state.stars) {
      final screenPos = state.worldToScreen(star.position, screenSize);

      // Skip if off-screen (with margin for glow)
      if (screenPos.dx < -50 ||
          screenPos.dx > screenSize.width + 50 ||
          screenPos.dy < -50 ||
          screenPos.dy > screenSize.height + 50) {
        continue;
      }

      // Calculate twinkle effect
      final twinkle = 0.85 + 0.15 * math.sin(animationPhase * 2 * math.pi + star.twinklePhase);
      final isSelected = state.selectedStarId == star.entryId;

      _drawStar(canvas, screenPos, star, twinkle, isSelected);
    }
  }

  void _drawStar(
    Canvas canvas,
    Offset screenPos,
    ConstellationStar star,
    double twinkle,
    bool isSelected,
  ) {
    final baseRadius = star.size * state.zoom;
    final effectiveRadius = baseRadius * (isSelected ? 1.3 : 1.0);

    // Layer 1: Outer glow (soft mood-colored blur)
    _starPaint.color = star.color.withValues(alpha: 0.15 * twinkle);
    _starPaint.maskFilter = MaskFilter.blur(BlurStyle.normal, effectiveRadius * 2.5);
    canvas.drawCircle(screenPos, effectiveRadius * 3, _starPaint);

    // Layer 2: Mid glow (brighter transition)
    _starPaint.color = star.color.withValues(alpha: 0.35 * twinkle);
    _starPaint.maskFilter = MaskFilter.blur(BlurStyle.normal, effectiveRadius * 1.2);
    canvas.drawCircle(screenPos, effectiveRadius * 2, _starPaint);

    // Layer 3: Core (white-tinted center)
    _starPaint.maskFilter = null;
    final coreColor = Color.lerp(star.color, Colors.white, 0.6)!;
    _starPaint.color = coreColor.withValues(alpha: 0.9 * twinkle);
    canvas.drawCircle(screenPos, effectiveRadius, _starPaint);

    // Layer 4: Sparkle (tiny bright point offset)
    final sparkleOffset = Offset(
      effectiveRadius * 0.3 * math.cos(star.twinklePhase),
      effectiveRadius * 0.3 * math.sin(star.twinklePhase) - effectiveRadius * 0.3,
    );
    _starPaint.color = Colors.white.withValues(alpha: 0.8 * twinkle);
    canvas.drawCircle(
      screenPos + sparkleOffset,
      effectiveRadius * 0.25,
      _starPaint,
    );

    // Layer 5: Photo indicator (small terra cotta dot)
    if (star.hasPhotos) {
      final indicatorOffset = Offset(effectiveRadius * 0.8, effectiveRadius * 0.8);
      _starPaint.color = _photoIndicatorColor.withValues(alpha: 0.9);
      canvas.drawCircle(
        screenPos + indicatorOffset,
        effectiveRadius * 0.3,
        _starPaint,
      );
    }

    // Selection ring
    if (isSelected) {
      _linePaint
        ..color = Colors.white.withValues(alpha: 0.8)
        ..strokeWidth = 1.5 * state.zoom
        ..style = PaintingStyle.stroke;
      canvas.drawCircle(screenPos, effectiveRadius * 1.8, _linePaint);
    }
  }

  @override
  bool shouldRepaint(ConstellationPainter oldDelegate) {
    return state != oldDelegate.state ||
        animationPhase != oldDelegate.animationPhase ||
        screenSize != oldDelegate.screenSize;
  }
}

/// Paints the background for the constellation view.
///
/// Deep navy background with subtle particle effects.
class ConstellationBackgroundPainter extends CustomPainter {
  final Offset offset;
  final double phase;

  ConstellationBackgroundPainter({
    required this.offset,
    this.phase = 0,
  });

  static final _random = math.Random(42);
  static List<_BackgroundStar>? _stars;

  // Background colors
  static const _bgCenter = Color(0xFF152238);
  static const _bgEdge = Color(0xFF0D1B2A);

  @override
  void paint(Canvas canvas, Size size) {
    // First, fill the entire canvas with the deep navy background
    final bgPaint = Paint()..style = PaintingStyle.fill;

    // Draw radial gradient background
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.longestSide;
    bgPaint.shader = ui.Gradient.radial(
      center,
      radius,
      [_bgCenter, _bgEdge, const Color(0xFF060E18)],
      [0.0, 0.6, 1.0],
    );
    canvas.drawRect(Offset.zero & size, bgPaint);
    bgPaint.shader = null;

    // Initialize background stars once
    _stars ??= List.generate(60, (i) => _BackgroundStar(
          x: _random.nextDouble() * 2000 - 1000,
          y: _random.nextDouble() * 2000 - 1000,
          size: 0.5 + _random.nextDouble() * 1.5,
          alpha: 0.1 + _random.nextDouble() * 0.2,
          twinklePhase: _random.nextDouble() * math.pi * 2,
        ));

    final paint = Paint()..style = PaintingStyle.fill;

    for (final star in _stars!) {
      // Parallax movement
      var x = (star.x - offset.dx * 0.1) % size.width;
      var y = (star.y - offset.dy * 0.1) % size.height;
      if (x < 0) x += size.width;
      if (y < 0) y += size.height;

      // Twinkle
      final twinkle = 0.7 + 0.3 * math.sin(phase * 4 * math.pi + star.twinklePhase);
      final alpha = star.alpha * twinkle;

      // Soft glow
      paint.color = const Color(0xFFFFF8E7).withValues(alpha: alpha * 0.3);
      canvas.drawCircle(Offset(x, y), star.size * 2, paint);

      // Bright center
      paint.color = const Color(0xFFFFFFFF).withValues(alpha: alpha);
      canvas.drawCircle(Offset(x, y), star.size, paint);
    }
  }

  @override
  bool shouldRepaint(ConstellationBackgroundPainter oldDelegate) =>
      offset != oldDelegate.offset || phase != oldDelegate.phase;
}

class _BackgroundStar {
  final double x;
  final double y;
  final double size;
  final double alpha;
  final double twinklePhase;

  _BackgroundStar({
    required this.x,
    required this.y,
    required this.size,
    required this.alpha,
    required this.twinklePhase,
  });
}
