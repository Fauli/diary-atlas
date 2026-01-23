import 'package:flutter/material.dart';

import '../../atlas/atlas_state.dart';
import 'particles_painter.dart';

/// Multi-layer parallax background for the atlas view.
///
/// Creates depth with 5 layers moving at different speeds:
/// 1. Deep gradient base (0.05x parallax)
/// 2. Water texture image (0.1x parallax)
/// 3. Caustic light animation (0.15x parallax)
/// 4. Floating particles (0.3x parallax)
/// 5. Vignette overlay (static)
class AtlasBackground extends StatefulWidget {
  final AtlasViewport viewport;

  const AtlasBackground({super.key, required this.viewport});

  @override
  State<AtlasBackground> createState() => _AtlasBackgroundState();
}

class _AtlasBackgroundState extends State<AtlasBackground>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    )..repeat();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final offset = widget.viewport.center;

    return AnimatedBuilder(
      animation: _animationController,
      builder: (context, child) {
        return Stack(
          clipBehavior: Clip.none,
          children: [
            // Layer 1: Deep gradient (static - no parallax to avoid edge visibility)
            Positioned.fill(
              child: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0xFF1A2A3A), // Deep teal
                      Color(0xFF264653), // Ocean blue
                      Color(0xFF2A9D8F), // Sea green
                    ],
                    stops: [0.0, 0.5, 1.0],
                  ),
                ),
              ),
            ),

            // Layer 2: Floating particles (parallax 0.3x)
            Positioned.fill(
              child: CustomPaint(
                painter: ParticlesPainter(
                  offset: offset,
                  particleCount: 25,
                  phase: _animationController.value,
                ),
              ),
            ),

            // Layer 4: Vignette overlay (static)
            Positioned.fill(
              child: IgnorePointer(
                child: Container(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      colors: [
                        Colors.transparent,
                        Colors.black.withValues(alpha: 0.2),
                        Colors.black.withValues(alpha: 0.35),
                      ],
                      stops: const [0.4, 0.85, 1.0],
                      radius: 1.4,
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Poetic empty state widget for when the atlas has no entries.
class AtlasEmptyState extends StatelessWidget {
  const AtlasEmptyState({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFF264653), // Deep teal
            Color(0xFF2A9D8F), // Sea green
          ],
        ),
      ),
      child: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 40),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Soft glow circle with icon
                Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFFFF8E7).withValues(alpha: 0.2),
                        blurRadius: 50,
                        spreadRadius: 20,
                      ),
                      BoxShadow(
                        color: const Color(0xFF81B29A).withValues(alpha: 0.15),
                        blurRadius: 80,
                        spreadRadius: 40,
                      ),
                    ],
                  ),
                  child: Center(
                    child: Icon(
                      Icons.auto_awesome,
                      size: 48,
                      color: Colors.white.withValues(alpha: 0.85),
                    ),
                  ),
                ),
                const SizedBox(height: 40),

                // Title
                Text(
                  'Your atlas awaits',
                  style: theme.textTheme.headlineMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),

                // Poetic subtitle
                Text(
                  'Each memory you write becomes\na place to return to',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: Colors.white.withValues(alpha: 0.7),
                    fontStyle: FontStyle.italic,
                    height: 1.6,
                  ),
                ),
                const SizedBox(height: 48),

                // Subtle hint
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.edit_outlined,
                      size: 18,
                      color: Colors.white.withValues(alpha: 0.5),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Write your first memory',
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: Colors.white.withValues(alpha: 0.5),
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
