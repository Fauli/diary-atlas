import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../atlas/atlas_state.dart';
import '../../atlas/renderer.dart';
import '../../domain/entry.dart';
import '../diary/diary_screen.dart'
    show
        entryRepositoryProvider,
        clusterRepositoryProvider,
        placementServiceProvider;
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

  AtlasStateNotifier(this._ref)
      : super(AtlasState.initial(const Size(400, 800)));

  Future<void> initialize(Size screenSize) async {
    if (_initialized && state.viewport.screenSize == screenSize) return;
    _initialized = true;

    final entryRepo = _ref.read(entryRepositoryProvider);
    final clusterRepo = _ref.read(clusterRepositoryProvider);

    final entries = await entryRepo.getAll();
    final clusters = await clusterRepo.getAll();

    // Assign positions to entries without atlas positions
    final positioned = await _ensurePositions(entries);

    state = AtlasState.fromEntries(positioned, clusters, screenSize);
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
class AtlasInteractiveView extends ConsumerStatefulWidget {
  const AtlasInteractiveView({super.key});

  @override
  ConsumerState<AtlasInteractiveView> createState() =>
      _AtlasInteractiveViewState();
}

class _AtlasInteractiveViewState extends ConsumerState<AtlasInteractiveView>
    with SingleTickerProviderStateMixin {
  // Gesture state
  Offset? _lastFocalPoint;
  double? _lastScale;

  // Momentum animation
  late AnimationController _momentumController;
  Offset _velocity = Offset.zero;

  @override
  void initState() {
    super.initState();
    _momentumController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
    _momentumController.addListener(_onMomentumTick);
  }

  @override
  void dispose() {
    _momentumController.dispose();
    super.dispose();
  }

  void _onMomentumTick() {
    if (!_momentumController.isAnimating) return;

    final t = _momentumController.value;
    final decay = 1.0 - t;
    final delta = _velocity * decay * 0.016; // ~60fps frame time

    final notifier = ref.read(atlasStateProvider.notifier);
    final state = ref.read(atlasStateProvider);
    notifier.updateViewport(state.viewport.pan(delta));
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(atlasStateProvider);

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
          child: Container(
            color: const Color(0xFFF5F5F0), // Warm paper background
            child: CustomPaint(
              painter: AtlasPainter(state),
              size: Size(constraints.maxWidth, constraints.maxHeight),
            ),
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
    final notifier = ref.read(atlasStateProvider.notifier);
    var viewport = ref.read(atlasStateProvider).viewport;

    // Handle pan
    if (_lastFocalPoint != null) {
      final delta = details.localFocalPoint - _lastFocalPoint!;
      viewport = viewport.pan(delta);
      _velocity = delta / 0.016; // Estimate velocity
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
    if (_velocity.distance > 100) {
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
      builder: (context) => Positioned(
        left: position.dx - 100,
        top: position.dy - 80,
        child: Material(
          elevation: 8,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.all(12),
            constraints: const BoxConstraints(maxWidth: 200),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  node.title ?? 'Untitled entry',
                  style: Theme.of(context).textTheme.titleSmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CustomPaint(
                      size: const Size(24, 24),
                      painter: NodePreviewPainter(
                        mood: node.mood,
                        hasPhotos: node.hasPhotos,
                      ),
                    ),
                    if (node.hasPhotos) ...[
                      const SizedBox(width: 8),
                      const Icon(Icons.photo, size: 16),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );

    overlay.insert(entry);

    // Remove after delay
    Future.delayed(const Duration(seconds: 2), () {
      entry.remove();
    });
  }
}
