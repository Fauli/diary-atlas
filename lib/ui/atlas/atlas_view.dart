import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../atlas/atlas_state.dart';
import '../../atlas/renderer.dart';
import '../../atlas/spatial_index.dart' show LODLevel;
import '../../domain/entry.dart';
import '../diary/diary_screen.dart'
    show
        entryRepositoryProvider,
        clusterRepositoryProvider,
        placementServiceProvider;
import 'atlas_background.dart';
import 'entry_drawer.dart';

/// Provider for atlas state.
final atlasStateProvider =
    StateNotifierProvider<AtlasStateNotifier, AtlasState>((ref) {
  return AtlasStateNotifier(ref);
});

/// State notifier for atlas state management.
class AtlasStateNotifier extends StateNotifier<AtlasState> {
  final Ref _ref;
  bool _initialized = false;

  /// Threshold for auto-rebuild vs prompt.
  static const int autoRebuildThreshold = 50;

  AtlasStateNotifier(this._ref)
      : super(AtlasState.initial(const Size(400, 800)));

  Future<void> initialize(Size screenSize) async {
    if (_initialized && state.viewport.screenSize == screenSize) return;
    _initialized = true;

    final entryRepo = _ref.read(entryRepositoryProvider);
    final clusterRepo = _ref.read(clusterRepositoryProvider);
    final placementService = _ref.read(placementServiceProvider);

    // Check if atlas needs rebuild due to algorithm version change
    final needsRebuild = await placementService.needsRebuild();

    if (needsRebuild) {
      final entryCount = await placementService.getEntryCount();

      if (entryCount <= autoRebuildThreshold) {
        // Auto-rebuild for small diaries
        await placementService.rebuildAll();
        await placementService.markRebuilt();
      } else {
        // Show prompt for larger diaries
        final entries = await entryRepo.getAll();
        final clusters = await clusterRepo.getAll();
        final positioned = await _ensurePositions(entries);
        state = AtlasState.fromEntries(positioned, clusters, screenSize)
            .copyWith(needsRebuild: true);
        return;
      }
    }

    final entries = await entryRepo.getAll();
    final clusters = await clusterRepo.getAll();

    // Assign positions to entries without atlas positions
    final positioned = await _ensurePositions(entries);

    state = AtlasState.fromEntries(positioned, clusters, screenSize);
  }

  /// Triggers a full atlas rebuild and reloads the state.
  Future<void> rebuildAtlas() async {
    final placementService = _ref.read(placementServiceProvider);
    final entryRepo = _ref.read(entryRepositoryProvider);
    final clusterRepo = _ref.read(clusterRepositoryProvider);

    // Show loading state
    state = state.copyWith(isLoading: true);

    // Perform rebuild
    await placementService.rebuildAll();
    await placementService.markRebuilt();

    // Reload entries and clusters
    final entries = await entryRepo.getAll();
    final clusters = await clusterRepo.getAll();

    // Update state with new data
    state = AtlasState.fromEntries(entries, clusters, state.viewport.screenSize);
  }

  Future<List<Entry>> _ensurePositions(List<Entry> entries) async {
    final placementService = _ref.read(placementServiceProvider);
    final entryRepo = _ref.read(entryRepositoryProvider);

    // Place all unpositioned entries using the placement service
    final unpositioned = entries.where((e) => e.atlasPosition == null).toList();
    for (final entry in unpositioned) {
      await placementService.placeEntry(entry);
    }

    // Re-fetch entries with updated positions
    if (unpositioned.isNotEmpty) {
      return await entryRepo.getAll();
    }

    return entries;
  }

  void updateViewport(AtlasViewport newViewport) {
    state = state.copyWith(viewport: newViewport);
  }

  void selectNode(String? nodeId) {
    state = state.copyWith(selectedNodeId: nodeId);
  }

  void clearSelection() {
    state = state.clearSelection();
  }

  void resizeViewport(Size newSize) {
    state = state.copyWith(
      viewport: state.viewport.resize(newSize),
    );
  }

  /// Animates the viewport to center on a node.
  AtlasViewport flyTo(String nodeId) {
    final node = state.nodes.where((n) => n.entryId == nodeId).firstOrNull;
    if (node == null) return state.viewport;

    return state.viewport.centerOn(node.position, newZoom: 1.5);
  }
}

/// Interactive atlas view with pan/zoom and node selection.
/// Features smooth momentum physics and animated transitions.
class AtlasInteractiveView extends ConsumerStatefulWidget {
  const AtlasInteractiveView({super.key});

  @override
  ConsumerState<AtlasInteractiveView> createState() =>
      _AtlasInteractiveViewState();
}

class _AtlasInteractiveViewState extends ConsumerState<AtlasInteractiveView>
    with TickerProviderStateMixin {
  // Gesture state
  Offset? _lastFocalPoint;
  double? _lastScale;

  // Momentum animation with improved physics
  late AnimationController _momentumController;
  Offset _velocity = Offset.zero;

  // Fly-to animation
  late AnimationController _flyToController;
  Animation<Offset>? _flyToAnimation;
  Animation<double>? _zoomAnimation;

  // Spring curve for natural feel
  static const _springCurve = Curves.easeOutCubic;

  @override
  void initState() {
    super.initState();
    _momentumController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _momentumController.addListener(_onMomentumTick);

    _flyToController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _flyToController.addListener(_onFlyToTick);
  }

  @override
  void dispose() {
    _momentumController.dispose();
    _flyToController.dispose();
    super.dispose();
  }

  void _onMomentumTick() {
    if (!_momentumController.isAnimating) return;

    // Use exponential decay for more natural deceleration
    final t = _momentumController.value;
    final decay = (1.0 - t) * (1.0 - t); // Quadratic decay
    final delta = _velocity * decay * 0.012;

    // Stop if velocity becomes negligible
    if (delta.distance < 0.5) {
      _momentumController.stop();
      return;
    }

    final notifier = ref.read(atlasStateProvider.notifier);
    final state = ref.read(atlasStateProvider);
    notifier.updateViewport(state.viewport.pan(delta));
  }

  void _onFlyToTick() {
    if (_flyToAnimation == null || _zoomAnimation == null) return;

    final notifier = ref.read(atlasStateProvider.notifier);
    final state = ref.read(atlasStateProvider);

    notifier.updateViewport(
      AtlasViewport(
        center: _flyToAnimation!.value,
        zoom: _zoomAnimation!.value,
        screenSize: state.viewport.screenSize,
      ),
    );
  }

  /// Smoothly animates the viewport to center on a position.
  void flyTo(Offset position, {double? zoom}) {
    final state = ref.read(atlasStateProvider);
    final currentCenter = state.viewport.center;
    final currentZoom = state.viewport.zoom;
    final targetZoom = zoom ?? currentZoom;

    _flyToAnimation = Tween<Offset>(
      begin: currentCenter,
      end: position,
    ).animate(CurvedAnimation(
      parent: _flyToController,
      curve: _springCurve,
    ));

    _zoomAnimation = Tween<double>(
      begin: currentZoom,
      end: targetZoom,
    ).animate(CurvedAnimation(
      parent: _flyToController,
      curve: _springCurve,
    ));

    _flyToController.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(atlasStateProvider);

    // Show poetic empty state when no entries
    if (state.nodes.isEmpty && !state.isLoading) {
      return const AtlasEmptyState();
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        // Initialize/resize on layout
        WidgetsBinding.instance.addPostFrameCallback((_) {
          ref.read(atlasStateProvider.notifier).initialize(
                Size(constraints.maxWidth, constraints.maxHeight),
              );
        });

        return GestureDetector(
          onScaleStart: _onScaleStart,
          onScaleUpdate: _onScaleUpdate,
          onScaleEnd: _onScaleEnd,
          onTapUp: _onTapUp,
          onLongPressStart: _onLongPressStart,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // Multi-layer parallax background
              Positioned.fill(
                child: AtlasBackground(viewport: state.viewport),
              ),
              // Base canvas with regions and nodes
              CustomPaint(
                painter: AtlasPainter(state),
                size: Size(constraints.maxWidth, constraints.maxHeight),
              ),
              // Semantic labels for accessible node navigation
              ..._buildSemanticOverlays(state),
              // Overlay photo thumbnails for nodes with photos
              ..._buildPhotoOverlays(state),
              // Rebuild prompt banner
              if (state.needsRebuild)
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: _RebuildBanner(
                    onRebuild: () {
                      ref.read(atlasStateProvider.notifier).rebuildAtlas();
                    },
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  void _onScaleStart(ScaleStartDetails details) {
    _momentumController.stop();
    _flyToController.stop();
    _lastFocalPoint = details.localFocalPoint;
    _lastScale = 1.0;
  }

  void _onScaleUpdate(ScaleUpdateDetails details) {
    final notifier = ref.read(atlasStateProvider.notifier);
    var viewport = ref.read(atlasStateProvider).viewport;

    // Handle pan
    if (_lastFocalPoint != null) {
      final delta = details.localFocalPoint - _lastFocalPoint!;
      viewport = viewport.pan(delta);
      // Smooth velocity estimation using weighted average
      _velocity = _velocity * 0.3 + (delta / 0.016) * 0.7;
    }

    // Handle zoom
    if (_lastScale != null && details.scale != 1.0) {
      final newZoom = viewport.zoom * (details.scale / _lastScale!);
      viewport = viewport.zoomAt(newZoom, details.localFocalPoint);
    }

    notifier.updateViewport(viewport);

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
    final state = ref.read(atlasStateProvider);
    final node = state.hitTest(details.localPosition);

    if (node != null) {
      // Select node and show drawer
      ref.read(atlasStateProvider.notifier).selectNode(node.entryId);
      _showEntryDrawer(context, node.entryId);
    } else {
      // Clear selection
      ref.read(atlasStateProvider.notifier).clearSelection();
    }
  }

  void _onLongPressStart(LongPressStartDetails details) {
    final state = ref.read(atlasStateProvider);
    final node = state.hitTest(details.localPosition);

    if (node != null) {
      // Show quick preview tooltip
      _showPreviewTooltip(context, details.globalPosition, node);
    }
  }

  /// Builds semantic overlays for accessible node navigation.
  /// Screen readers can use these to navigate atlas nodes.
  List<Widget> _buildSemanticOverlays(AtlasState state) {
    final viewport = state.viewport;
    final lod = state.lodLevel;

    // Only provide semantics at visible zoom levels
    if (lod == LODLevel.hidden) {
      return [];
    }

    return state.visibleNodes.map((node) {
      final screenPos = viewport.worldToScreen(node.position);
      final radius = AtlasNode.radius * viewport.zoom;
      final hitSize = (radius * 2).clamp(44.0, 96.0); // Minimum 44px for accessibility

      // Build accessible label
      final label = _buildNodeAccessibilityLabel(node);

      return Positioned(
        left: screenPos.dx - hitSize / 2,
        top: screenPos.dy - hitSize / 2,
        child: Semantics(
          label: label,
          button: true,
          onTap: () {
            ref.read(atlasStateProvider.notifier).selectNode(node.entryId);
            _showEntryDrawer(context, node.entryId);
          },
          child: ExcludeSemantics(
            child: SizedBox(
              width: hitSize,
              height: hitSize,
            ),
          ),
        ),
      );
    }).toList();
  }

  /// Builds an accessibility label for a node.
  String _buildNodeAccessibilityLabel(AtlasNode node) {
    final parts = <String>[];

    // Title or default
    if (node.title != null && node.title!.isNotEmpty) {
      parts.add(node.title!);
    } else {
      parts.add('Memory entry');
    }

    // Mood description
    final moodLabel = _getMoodLabel(node.mood);
    parts.add(moodLabel);

    // Photo indicator
    if (node.hasPhotos) {
      parts.add('has photos');
    }

    return parts.join(', ');
  }

  /// Gets a human-readable mood label.
  String _getMoodLabel(Mood mood) {
    if (mood.valence >= 0.3 && mood.arousal >= 0.3) return 'excited';
    if (mood.valence >= 0.3 && mood.arousal >= 0) return 'happy';
    if (mood.valence >= 0.3) return 'calm';
    if (mood.valence >= 0 && mood.arousal >= 0.3) return 'alert';
    if (mood.valence >= 0 && mood.arousal >= -0.3) return 'neutral';
    if (mood.valence >= 0) return 'relaxed';
    if (mood.valence >= -0.3 && mood.arousal >= 0.3) return 'tense';
    if (mood.valence >= -0.3 && mood.arousal >= 0) return 'uneasy';
    if (mood.valence >= -0.3) return 'tired';
    if (mood.arousal >= 0.3) return 'anxious';
    if (mood.arousal >= 0) return 'frustrated';
    return 'sad';
  }

  /// Builds positioned photo thumbnail widgets for nodes with photos.
  List<Widget> _buildPhotoOverlays(AtlasState state) {
    final viewport = state.viewport;
    final lod = state.lodLevel;

    // Only show photos at full or simplified LOD
    if (lod != LODLevel.full && lod != LODLevel.simplified) {
      return [];
    }

    // Only show photos when zoomed in enough
    if (viewport.zoom < 0.4) {
      return [];
    }

    final photoNodes = state.visibleNodes
        .where((n) => n.hasPhotos && n.thumbPath != null)
        .toList();

    return photoNodes.map((node) {
      final screenPos = viewport.worldToScreen(node.position);
      final baseRadius = AtlasNode.radius * viewport.zoom;
      final radius = baseRadius * node.sizeMultiplier;

      return Positioned(
        left: screenPos.dx - radius,
        top: screenPos.dy - radius,
        child: _PhotoNodeOverlay(
          node: node,
          size: radius * 2,
          isSelected: state.selectedNodeId == node.entryId,
        ),
      );
    }).toList();
  }

  void _showEntryDrawer(BuildContext context, String entryId) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => EntryDrawer(entryId: entryId),
    );
  }

  void _showPreviewTooltip(
    BuildContext context,
    Offset position,
    AtlasNode node,
  ) {
    final overlay = Overlay.of(context);
    late OverlayEntry entry;

    entry = OverlayEntry(
      builder: (context) => _AnimatedTooltip(
        position: position,
        node: node,
        onDismiss: () => entry.remove(),
      ),
    );

    overlay.insert(entry);
  }
}

/// Animated tooltip with fade-in and scale animation.
class _AnimatedTooltip extends StatefulWidget {
  final Offset position;
  final AtlasNode node;
  final VoidCallback onDismiss;

  const _AnimatedTooltip({
    required this.position,
    required this.node,
    required this.onDismiss,
  });

  @override
  State<_AnimatedTooltip> createState() => _AnimatedTooltipState();
}

class _AnimatedTooltipState extends State<_AnimatedTooltip>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );

    _fadeAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );

    _scaleAnimation = Tween<double>(begin: 0.8, end: 1).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutBack),
    );

    _controller.forward();

    // Auto dismiss after delay
    Future.delayed(const Duration(seconds: 2), _dismiss);
  }

  void _dismiss() async {
    if (!mounted) return;
    await _controller.reverse();
    widget.onDismiss();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Positioned(
      left: widget.position.dx - 100,
      top: widget.position.dy - 90,
      child: FadeTransition(
        opacity: _fadeAnimation,
        child: ScaleTransition(
          scale: _scaleAnimation,
          alignment: Alignment.bottomCenter,
          child: Material(
            elevation: 12,
            shadowColor: Colors.black.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.all(14),
              constraints: const BoxConstraints(maxWidth: 200),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: theme.colorScheme.outline.withValues(alpha: 0.1),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CustomPaint(
                        size: const Size(32, 32),
                        painter: NodePreviewPainter(
                          mood: widget.node.mood,
                          hasPhotos: widget.node.hasPhotos,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Flexible(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.node.title ?? 'Untitled entry',
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (widget.node.hasPhotos) ...[
                              const SizedBox(height: 2),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.photo_outlined,
                                    size: 12,
                                    color: theme.colorScheme.outline,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    'Has photos',
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: theme.colorScheme.outline,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Photo thumbnail overlay for atlas nodes.
class _PhotoNodeOverlay extends StatelessWidget {
  final AtlasNode node;
  final double size;
  final bool isSelected;

  const _PhotoNodeOverlay({
    required this.node,
    required this.size,
    required this.isSelected,
  });

  @override
  Widget build(BuildContext context) {
    final moodColor = _moodToColor(node.mood);

    return IgnorePointer(
      // Let taps pass through to the GestureDetector below
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: isSelected ? Colors.white : moodColor,
            width: isSelected ? 3.0 : 2.5,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.15),
              blurRadius: 6,
              offset: const Offset(2, 2),
            ),
            if (isSelected)
              BoxShadow(
                color: moodColor.withValues(alpha: 0.4),
                blurRadius: 12,
                spreadRadius: 2,
              ),
          ],
        ),
        child: ClipOval(
          child: Image.file(
            File(node.thumbPath!),
            fit: BoxFit.cover,
            errorBuilder: (context, error, stack) {
              // Fall back to mood emoji on error
              return Container(
                color: moodColor.withValues(alpha: 0.2),
                child: Center(
                  child: Text(
                    _moodToEmoji(node.mood),
                    style: TextStyle(fontSize: size * 0.5),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Color _moodToColor(Mood mood) {
    // Warm palette colors
    if (mood.valence >= 0.3) return const Color(0xFFE07A5F); // Terra cotta
    if (mood.valence >= 0) return const Color(0xFF81B29A); // Sage
    if (mood.valence >= -0.3) return const Color(0xFFD4A574); // Gold
    return const Color(0xFFB8A9C9); // Lavender
  }

  String _moodToEmoji(Mood mood) {
    if (mood.valence >= 0 && mood.arousal >= 0) return '😊';
    if (mood.valence >= 0 && mood.arousal < 0) return '😌';
    if (mood.valence < 0 && mood.arousal >= 0) return '😤';
    return '😔';
  }
}

/// Banner prompting user to rebuild the atlas after algorithm update.
class _RebuildBanner extends StatelessWidget {
  final VoidCallback onRebuild;

  const _RebuildBanner({required this.onRebuild});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Material(
      elevation: 2,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: theme.colorScheme.primaryContainer,
        ),
        child: SafeArea(
          bottom: false,
          child: Row(
            children: [
              Icon(
                Icons.auto_awesome,
                color: theme.colorScheme.onPrimaryContainer,
                size: 20,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Your atlas needs updating',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onPrimaryContainer,
                  ),
                ),
              ),
              TextButton(
                onPressed: onRebuild,
                child: Text(
                  'Rebuild',
                  style: TextStyle(
                    color: theme.colorScheme.onPrimaryContainer,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
