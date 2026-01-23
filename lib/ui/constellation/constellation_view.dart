import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../constellation/constellation_state.dart';
import '../atlas/entry_drawer.dart';
import 'constellation_painter.dart';

/// Interactive constellation view with pan/zoom and star selection.
///
/// Features smooth momentum physics and twinkle animation.
class ConstellationView extends ConsumerStatefulWidget {
  const ConstellationView({super.key});

  @override
  ConsumerState<ConstellationView> createState() => _ConstellationViewState();
}

class _ConstellationViewState extends ConsumerState<ConstellationView>
    with TickerProviderStateMixin {
  // Gesture state
  Offset? _lastFocalPoint;
  double? _lastScale;

  // Momentum animation
  late AnimationController _momentumController;
  Offset _velocity = Offset.zero;

  // Twinkle animation (continuous)
  late AnimationController _twinkleController;

  // Screen size for hit testing
  Size _screenSize = Size.zero;

  @override
  void initState() {
    super.initState();

    _momentumController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _momentumController.addListener(_onMomentumTick);

    _twinkleController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    )..repeat();
  }

  @override
  void dispose() {
    _momentumController.dispose();
    _twinkleController.dispose();
    super.dispose();
  }

  void _onMomentumTick() {
    if (!_momentumController.isAnimating) return;

    // Exponential decay for natural deceleration
    final t = _momentumController.value;
    final decay = (1.0 - t) * (1.0 - t);
    final delta = _velocity * decay * 0.012;

    // Stop if velocity becomes negligible
    if (delta.distance < 0.5) {
      _momentumController.stop();
      return;
    }

    ref.read(constellationStateProvider.notifier).pan(delta);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(constellationStateProvider);

    return LayoutBuilder(
      builder: (context, constraints) {
        _screenSize = Size(constraints.maxWidth, constraints.maxHeight);

        return GestureDetector(
          onScaleStart: _onScaleStart,
          onScaleUpdate: _onScaleUpdate,
          onScaleEnd: _onScaleEnd,
          onTapUp: _onTapUp,
          child: AnimatedBuilder(
            animation: _twinkleController,
            builder: (context, child) {
              return CustomPaint(
                painter: ConstellationBackgroundPainter(
                  offset: state.center,
                  phase: _twinkleController.value,
                ),
                foregroundPainter: ConstellationPainter(
                  state: state,
                  screenSize: _screenSize,
                  animationPhase: _twinkleController.value,
                ),
                size: _screenSize,
              );
            },
          ),
        );
      },
    );
  }

  void _onScaleStart(ScaleStartDetails details) {
    _momentumController.stop();
    _lastFocalPoint = details.localFocalPoint;
    _lastScale = 1.0;
  }

  void _onScaleUpdate(ScaleUpdateDetails details) {
    final notifier = ref.read(constellationStateProvider.notifier);
    final state = ref.read(constellationStateProvider);

    // Handle pan
    if (_lastFocalPoint != null) {
      final delta = details.localFocalPoint - _lastFocalPoint!;
      notifier.pan(delta);
      // Smooth velocity estimation
      _velocity = _velocity * 0.3 + (delta / 0.016) * 0.7;
    }

    // Handle zoom
    if (_lastScale != null && details.scale != 1.0) {
      final newZoom = state.zoom * (details.scale / _lastScale!);
      notifier.zoomAt(newZoom, details.localFocalPoint, _screenSize);
    }

    _lastFocalPoint = details.localFocalPoint;
    _lastScale = details.scale;
  }

  void _onScaleEnd(ScaleEndDetails details) {
    // Start momentum animation if velocity is significant
    if (_velocity.distance > 80) {
      _momentumController.forward(from: 0);
    }

    _lastFocalPoint = null;
    _lastScale = null;
  }

  void _onTapUp(TapUpDetails details) {
    final state = ref.read(constellationStateProvider);
    final star = state.hitTest(details.localPosition, _screenSize);

    if (star != null) {
      ref.read(constellationStateProvider.notifier).selectStar(star.entryId);
      _showEntryDrawer(context, star.entryId);
    } else {
      ref.read(constellationStateProvider.notifier).clearSelection();
    }
  }

  void _showEntryDrawer(BuildContext context, String entryId) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => EntryDrawer(entryId: entryId),
    );
  }
}

/// Empty state for the constellation when no entries exist for the year.
class ConstellationEmptyState extends StatelessWidget {
  final int year;

  const ConstellationEmptyState({super.key, required this.year});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Soft glow circle
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFFFF8E7).withValues(alpha: 0.15),
                    blurRadius: 40,
                    spreadRadius: 15,
                  ),
                ],
              ),
              child: Center(
                child: Icon(
                  Icons.auto_awesome,
                  size: 40,
                  color: Colors.white.withValues(alpha: 0.7),
                ),
              ),
            ),
            const SizedBox(height: 32),
            Text(
              'No memories in $year',
              style: theme.textTheme.headlineSmall?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              'Your constellation will form as you\nadd entries throughout the year',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: Colors.white.withValues(alpha: 0.6),
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
