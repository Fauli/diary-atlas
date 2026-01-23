import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Paints subtle floating particles (dust motes, stars) for atmosphere.
///
/// Particles move with parallax and gentle drift animation for a
/// dreamy, ethereal effect in the atlas view.
class ParticlesPainter extends CustomPainter {
  final Offset offset;
  final int particleCount;
  final double phase;

  ParticlesPainter({
    required this.offset,
    this.particleCount = 30,
    this.phase = 0,
  });

  static final _particlePaint = Paint()..style = PaintingStyle.fill;
  static final _random = math.Random(42); // Seeded for consistency
  static List<_Particle>? _particles;

  @override
  void paint(Canvas canvas, Size size) {
    // Initialize particles once with seeded randomness
    _particles ??= List.generate(particleCount, (i) => _Particle(
      x: _random.nextDouble() * 3000 - 1500,
      y: _random.nextDouble() * 3000 - 1500,
      size: 1.0 + _random.nextDouble() * 2.5,
      alpha: 0.15 + _random.nextDouble() * 0.25,
      drift: _random.nextDouble() * math.pi * 2,
      twinklePhase: _random.nextDouble() * math.pi * 2,
    ));

    for (final p in _particles!) {
      // Parallax offset + gentle vertical drift
      final driftY = math.sin(phase * 2 * math.pi + p.drift) * 8;
      final driftX = math.cos(phase * 2 * math.pi * 0.7 + p.drift) * 4;

      var x = (p.x - offset.dx * 0.3 + driftX) % size.width;
      var y = (p.y - offset.dy * 0.3 + driftY) % size.height;

      // Wrap around screen edges
      if (x < 0) x += size.width;
      if (y < 0) y += size.height;

      // Subtle twinkle effect
      final twinkle = 0.7 + 0.3 * math.sin(phase * 4 * math.pi + p.twinklePhase);
      final alpha = p.alpha * twinkle;

      // Soft outer glow
      _particlePaint.color = const Color(0xFFFFF8E7).withValues(alpha: alpha * 0.3);
      canvas.drawCircle(Offset(x, y), p.size * 2, _particlePaint);

      // Bright center
      _particlePaint.color = const Color(0xFFFFFFFF).withValues(alpha: alpha);
      canvas.drawCircle(Offset(x, y), p.size, _particlePaint);
    }
  }

  @override
  bool shouldRepaint(ParticlesPainter old) =>
      offset != old.offset || phase != old.phase;
}

class _Particle {
  final double x;
  final double y;
  final double size;
  final double alpha;
  final double drift;
  final double twinklePhase;

  _Particle({
    required this.x,
    required this.y,
    required this.size,
    required this.alpha,
    required this.drift,
    required this.twinklePhase,
  });
}

/// Paints animated caustic light patterns like sunlight through water.
class CausticsPainter extends CustomPainter {
  final double phase;
  final Offset offset;

  CausticsPainter({
    required this.phase,
    required this.offset,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.fill
      ..color = const Color(0xFFFFFFFF).withValues(alpha: 0.04);

    // Draw several overlapping caustic shapes
    for (int i = 0; i < 5; i++) {
      final phaseOffset = i * 0.2;
      final x = (size.width * 0.5 +
          math.sin((phase + phaseOffset) * 2 * math.pi) * size.width * 0.3 -
          offset.dx * 0.15) % size.width;
      final y = (size.height * 0.4 +
          math.cos((phase + phaseOffset) * 2 * math.pi * 0.7) * size.height * 0.2 -
          offset.dy * 0.15) % size.height;

      final radius = 80 + math.sin((phase + phaseOffset) * 4 * math.pi) * 30;

      // Soft caustic blob
      paint.maskFilter = const MaskFilter.blur(BlurStyle.normal, 40);
      canvas.drawCircle(Offset(x, y), radius, paint);
    }
  }

  @override
  bool shouldRepaint(CausticsPainter old) =>
      phase != old.phase || offset != old.offset;
}
