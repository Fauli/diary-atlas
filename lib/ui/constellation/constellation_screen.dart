import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../constellation/constellation_state.dart';
import 'constellation_view.dart';
import 'year_selector.dart';

/// Main screen for the Year Constellation feature.
///
/// Shows diary entries as stars in a spiral galaxy pattern,
/// organized by time through the year.
class ConstellationScreen extends ConsumerStatefulWidget {
  const ConstellationScreen({super.key});

  @override
  ConsumerState<ConstellationScreen> createState() => _ConstellationScreenState();
}

class _ConstellationScreenState extends ConsumerState<ConstellationScreen> {
  @override
  void initState() {
    super.initState();
    // Initialize constellation after first frame
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final year = ref.read(constellationYearProvider);
      ref.read(constellationStateProvider.notifier).initialize(year);
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(constellationStateProvider);

    return Scaffold(
      backgroundColor: const Color(0xFF0D1B2A), // Deep navy
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Colors.white,
        title: const CompactYearSelector(),
        centerTitle: true,
        actions: [
          // Reset view button
          IconButton(
            icon: const Icon(Icons.center_focus_strong),
            onPressed: () {
              ref.read(constellationStateProvider.notifier).resetView();
            },
            tooltip: 'Reset view',
          ),
        ],
      ),
      body: Stack(
        children: [
          // Deep navy background with gradient
          Positioned.fill(
            child: Container(
              decoration: const BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment.center,
                  radius: 1.2,
                  colors: [
                    Color(0xFF152238), // Slightly lighter center
                    Color(0xFF0D1B2A), // Deep navy
                    Color(0xFF060E18), // Nearly black edges
                  ],
                  stops: [0.0, 0.6, 1.0],
                ),
              ),
            ),
          ),

          // Main content
          if (state.isLoading)
            const Center(
              child: CircularProgressIndicator(
                color: Colors.white54,
              ),
            )
          else if (state.stars.isEmpty)
            ConstellationEmptyState(year: state.year)
          else
            const Positioned.fill(
              child: ConstellationView(),
            ),

          // Year selector at bottom
          if (!state.isLoading && state.stars.isNotEmpty)
            const Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: YearSelector(),
            ),

          // Stats overlay (top right)
          if (!state.isLoading && state.stars.isNotEmpty)
            Positioned(
              top: 100,
              right: 16,
              child: _StatsOverlay(state: state),
            ),
        ],
      ),
    );
  }
}

/// Shows statistics about the constellation.
class _StatsOverlay extends StatelessWidget {
  final ConstellationState state;

  const _StatsOverlay({required this.state});

  @override
  Widget build(BuildContext context) {
    final entriesWithPhotos = state.stars.where((s) => s.hasPhotos).length;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.1),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '${state.stars.length}',
            style: const TextStyle(
              fontFamily: 'DM Sans',
              fontSize: 24,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
          Text(
            state.stars.length == 1 ? 'memory' : 'memories',
            style: TextStyle(
              fontFamily: 'DM Sans',
              fontSize: 11,
              color: Colors.white.withValues(alpha: 0.6),
            ),
          ),
          if (entriesWithPhotos > 0) ...[
            const SizedBox(height: 4),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.photo_outlined,
                  size: 12,
                  color: Colors.white.withValues(alpha: 0.5),
                ),
                const SizedBox(width: 4),
                Text(
                  '$entriesWithPhotos',
                  style: TextStyle(
                    fontFamily: 'DM Sans',
                    fontSize: 11,
                    color: Colors.white.withValues(alpha: 0.5),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
