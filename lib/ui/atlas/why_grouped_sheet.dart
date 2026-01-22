import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entry.dart';
import '../diary/diary_screen.dart' show entryRepositoryProvider;

/// Shows why an entry was grouped with others (AI explainability).
///
/// Displays:
/// - Similar entries that influenced the grouping
/// - Common themes/tags
/// - Human-readable explanation
class WhyGroupedSheet extends ConsumerStatefulWidget {
  final Entry entry;

  const WhyGroupedSheet({super.key, required this.entry});

  @override
  ConsumerState<WhyGroupedSheet> createState() => _WhyGroupedSheetState();

  /// Shows the sheet as a modal bottom sheet.
  static Future<void> show(BuildContext context, Entry entry) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => WhyGroupedSheet(entry: entry),
    );
  }
}

class _WhyGroupedSheetState extends ConsumerState<WhyGroupedSheet> {
  List<Entry>? _similarEntries;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSimilarEntries();
  }

  Future<void> _loadSimilarEntries() async {
    final explanation = widget.entry.groupingExplanation;
    if (explanation == null || explanation.similarEntries.isEmpty) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
      return;
    }

    final repository = ref.read(entryRepositoryProvider);
    final entries = <Entry>[];

    for (final id in explanation.similarEntries) {
      final entry = await repository.getById(id);
      if (entry != null) {
        entries.add(entry);
      }
    }

    if (mounted) {
      setState(() {
        _similarEntries = entries;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final explanation = widget.entry.groupingExplanation;

    return DraggableScrollableSheet(
      initialChildSize: 0.5,
      minChildSize: 0.3,
      maxChildSize: 0.9,
      expand: false,
      builder: (context, scrollController) {
        return Column(
          children: [
            const SizedBox(height: 12),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(
                    Icons.auto_awesome,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Why This Grouping?',
                      style: theme.textTheme.titleLarge,
                    ),
                  ),
                  if (widget.entry.manualClusterOverride)
                    Chip(
                      label: const Text('Manual'),
                      backgroundColor: theme.colorScheme.secondaryContainer,
                      labelStyle: TextStyle(
                        color: theme.colorScheme.onSecondaryContainer,
                        fontSize: 12,
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : ListView(
                      controller: scrollController,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      children: [
                        if (widget.entry.manualClusterOverride)
                          _buildManualOverrideCard(theme)
                        else if (explanation == null)
                          _buildNoExplanationCard(theme)
                        else ...[
                          if (explanation.reason != null)
                            _buildExplanationCard(theme, explanation.reason!),
                          if (explanation.commonThemes.isNotEmpty)
                            _buildThemesCard(theme, explanation.commonThemes),
                          if (_similarEntries != null &&
                              _similarEntries!.isNotEmpty)
                            _buildSimilarEntriesCard(theme),
                        ],
                        const SizedBox(height: 24),
                      ],
                    ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildManualOverrideCard(ThemeData theme) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(
              Icons.touch_app,
              color: theme.colorScheme.secondary,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Manually Placed',
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'You moved this entry to this cluster. '
                    'AI will not automatically reassign it.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNoExplanationCard(ThemeData theme) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(
              Icons.info_outline,
              color: theme.colorScheme.outline,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Baseline Clustering',
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'This entry was grouped using mood and tag similarity. '
                    'Enable AI clustering in settings for more detailed explanations.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildExplanationCard(ThemeData theme, String explanation) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.lightbulb_outline,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 12),
                Text(
                  'AI Analysis',
                  style: theme.textTheme.titleMedium,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              explanation,
              style: theme.textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildThemesCard(ThemeData theme, List<String> themes) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.label_outline,
                  color: theme.colorScheme.tertiary,
                ),
                const SizedBox(width: 12),
                Text(
                  'Common Themes',
                  style: theme.textTheme.titleMedium,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: themes.map((theme) {
                return Chip(
                  label: Text(theme),
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSimilarEntriesCard(ThemeData theme) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.people_outline,
                  color: theme.colorScheme.secondary,
                ),
                const SizedBox(width: 12),
                Text(
                  'Similar Entries',
                  style: theme.textTheme.titleMedium,
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...(_similarEntries ?? []).map((entry) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _SimilarEntryTile(entry: entry),
              );
            }),
          ],
        ),
      ),
    );
  }
}

class _SimilarEntryTile extends StatelessWidget {
  final Entry entry;

  const _SimilarEntryTile({required this.entry});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          // Mood indicator
          Container(
            width: 8,
            height: 40,
            decoration: BoxDecoration(
              color: _getMoodColor(entry.mood),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.title ?? 'Untitled',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  _formatDate(entry.occurredAt),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          if (entry.tags.isNotEmpty)
            Text(
              entry.tags.first,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.primary,
              ),
            ),
        ],
      ),
    );
  }

  Color _getMoodColor(Mood mood) {
    // Map valence/arousal to color
    final hue = ((mood.valence + 1) / 2 * 120).clamp(0.0, 120.0); // Red to Green
    final saturation = ((mood.arousal + 1) / 2 * 0.5 + 0.5).clamp(0.5, 1.0);
    return HSLColor.fromAHSL(1.0, hue, saturation, 0.5).toColor();
  }

  String _formatDate(DateTime date) {
    final months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${months[date.month - 1]} ${date.day}, ${date.year}';
  }
}
