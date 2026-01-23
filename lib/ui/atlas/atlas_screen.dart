import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../constellation/constellation_screen.dart';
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
      backgroundColor: const Color(0xFF2A9D8F), // Match gradient bottom edge
      appBar: AppBar(
        title: const Text('Atlas'),
        actions: [
          // Year constellation
          IconButton(
            icon: const Icon(Icons.auto_awesome),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (context) => const ConstellationScreen(),
                ),
              );
            },
            tooltip: 'Year Constellation',
          ),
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

class _EmptyAtlas extends StatefulWidget {
  @override
  State<_EmptyAtlas> createState() => _EmptyAtlasState();
}

class _EmptyAtlasState extends State<_EmptyAtlas>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;
  late Animation<double> _slideAnimation;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    _fadeAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0, 0.6, curve: Curves.easeOut),
      ),
    );

    _slideAnimation = Tween<double>(begin: 30, end: 0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0, 0.6, curve: Curves.easeOutCubic),
      ),
    );

    _pulseAnimation = Tween<double>(begin: 1, end: 1.1).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.6, 1, curve: Curves.easeInOut),
      ),
    );

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFFF8F6F1),
            Color(0xFFF2EFE8),
          ],
        ),
      ),
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) => Center(
          child: Opacity(
            opacity: _fadeAnimation.value,
            child: Transform.translate(
              offset: Offset(0, _slideAnimation.value),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Animated compass icon with expanding circles
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      // Expanding rings
                      ...List.generate(3, (i) {
                        final delay = i * 0.15;
                        final ringProgress = ((_controller.value - delay) / (1 - delay)).clamp(0.0, 1.0);
                        return Container(
                          width: 100 + (i * 30) + (ringProgress * 20),
                          height: 100 + (i * 30) + (ringProgress * 20),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: theme.colorScheme.primary.withValues(
                                alpha: 0.1 * (1 - ringProgress),
                              ),
                              width: 1.5,
                            ),
                          ),
                        );
                      }),
                      // Main icon
                      Transform.scale(
                        scale: _pulseAnimation.value,
                        child: Container(
                          width: 100,
                          height: 100,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                theme.colorScheme.primaryContainer.withValues(alpha: 0.5),
                                theme.colorScheme.secondaryContainer.withValues(alpha: 0.3),
                              ],
                            ),
                          ),
                          child: Icon(
                            Icons.explore_rounded,
                            size: 48,
                            color: theme.colorScheme.primary.withValues(alpha: 0.7),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 32),
                  Text(
                    'Your Atlas Awaits',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      color: theme.colorScheme.onSurface,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 48),
                    child: Text(
                      'Each memory becomes a star in your personal atlas.\nStart by creating your first entry.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        height: 1.5,
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),
                  FilledButton.icon(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Create First Memory'),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 14,
                      ),
                    ),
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
