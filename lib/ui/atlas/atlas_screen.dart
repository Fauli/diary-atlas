import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'atlas_view.dart';

/// Main atlas screen with interactive pan/zoom view.
class AtlasScreen extends ConsumerStatefulWidget {
  const AtlasScreen({super.key});

  @override
  ConsumerState<AtlasScreen> createState() => _AtlasScreenState();
}

class _AtlasScreenState extends ConsumerState<AtlasScreen> {
  @override
  void initState() {
    super.initState();
    // Trigger initialization after first frame
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeAtlas();
    });
  }

  void _initializeAtlas() {
    final size = MediaQuery.of(context).size;
    ref.read(atlasStateProvider.notifier).initialize(size);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(atlasStateProvider);
    final isLoading = state.isLoading;
    final hasNodes = state.nodes.isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Atlas'),
        actions: [
          // Zoom controls
          IconButton(
            icon: const Icon(Icons.remove),
            onPressed: _zoomOut,
            tooltip: 'Zoom out',
          ),
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: _zoomIn,
            tooltip: 'Zoom in',
          ),
          IconButton(
            icon: const Icon(Icons.center_focus_strong),
            onPressed: _resetView,
            tooltip: 'Reset view',
          ),
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : hasNodes
              ? const AtlasInteractiveView()
              : _EmptyAtlas(),
      floatingActionButton: hasNodes && !isLoading
          ? FloatingActionButton.small(
              onPressed: () => Navigator.of(context).pop(),
              tooltip: 'Back to diary',
              child: const Icon(Icons.list),
            )
          : null,
    );
  }

  void _zoomIn() {
    final notifier = ref.read(atlasStateProvider.notifier);
    final state = ref.read(atlasStateProvider);
    final viewport = state.viewport;
    final center = Offset(
      viewport.screenSize.width / 2,
      viewport.screenSize.height / 2,
    );
    notifier.updateViewport(viewport.zoomAt(viewport.zoom * 1.5, center));
  }

  void _zoomOut() {
    final notifier = ref.read(atlasStateProvider.notifier);
    final state = ref.read(atlasStateProvider);
    final viewport = state.viewport;
    final center = Offset(
      viewport.screenSize.width / 2,
      viewport.screenSize.height / 2,
    );
    notifier.updateViewport(viewport.zoomAt(viewport.zoom / 1.5, center));
  }

  void _resetView() {
    final notifier = ref.read(atlasStateProvider.notifier);
    final state = ref.read(atlasStateProvider);
    notifier.updateViewport(
      state.viewport.centerOn(Offset.zero, newZoom: 1.0),
    );
  }
}

class _EmptyAtlas extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      color: const Color(0xFFF5F5F0),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.explore_outlined,
              size: 80,
              color: theme.colorScheme.outline,
            ),
            const SizedBox(height: 24),
            Text(
              'Your Atlas is Empty',
              style: theme.textTheme.headlineSmall?.copyWith(
                color: theme.colorScheme.outline,
              ),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 48),
              child: Text(
                'Create diary entries to see them appear as nodes in your personal memory atlas.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.outline,
                ),
              ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.add),
              label: const Text('Create Entry'),
            ),
          ],
        ),
      ),
    );
  }
}
