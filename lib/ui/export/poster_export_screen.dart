import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:printing/printing.dart';

import '../../domain/entry.dart';
import '../../export/pdf_poster_service.dart';
import '../diary/diary_screen.dart' show entryRepositoryProvider;

/// Screen for configuring and exporting a PDF poster of the atlas.
class PosterExportScreen extends ConsumerStatefulWidget {
  const PosterExportScreen({super.key});

  @override
  ConsumerState<PosterExportScreen> createState() => _PosterExportScreenState();
}

class _PosterExportScreenState extends ConsumerState<PosterExportScreen> {
  PosterConfig _config = const PosterConfig();
  List<Entry>? _entries;
  bool _isLoading = true;
  String? _customTitle;

  @override
  void initState() {
    super.initState();
    _loadEntries();
  }

  Future<void> _loadEntries() async {
    final repository = ref.read(entryRepositoryProvider);
    final entries = await repository.getAll();
    if (mounted) {
      setState(() {
        _entries = entries;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Export Poster'),
        actions: [
          IconButton(
            onPressed: _entries != null && _entries!.isNotEmpty
                ? _showPreview
                : null,
            icon: const Icon(Icons.preview),
            tooltip: 'Preview',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _entries == null || _entries!.isEmpty
              ? _buildEmptyState(theme)
              : _buildConfigForm(theme),
      bottomNavigationBar: _entries != null && _entries!.isNotEmpty
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: FilledButton.icon(
                  onPressed: _exportPoster,
                  icon: const Icon(Icons.picture_as_pdf),
                  label: const Text('Export PDF'),
                ),
              ),
            )
          : null,
    );
  }

  Widget _buildEmptyState(ThemeData theme) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.photo_album_outlined,
            size: 64,
            color: theme.colorScheme.outline,
          ),
          const SizedBox(height: 16),
          Text(
            'No memories to export',
            style: theme.textTheme.titleMedium?.copyWith(
              color: theme.colorScheme.outline,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Add some diary entries first',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.outline,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildConfigForm(ThemeData theme) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Entry count info
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Icon(
                  Icons.auto_awesome,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${_entries!.length} memories',
                        style: theme.textTheme.titleMedium,
                      ),
                      Text(
                        'Will be included in your poster',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.outline,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),

        // Paper Size
        Text(
          'Paper Size',
          style: theme.textTheme.titleSmall?.copyWith(
            color: theme.colorScheme.primary,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: PosterSize.values.map((size) {
            final isSelected = _config.size == size;
            return ChoiceChip(
              label: Text(size.label),
              selected: isSelected,
              onSelected: (selected) {
                if (selected) {
                  setState(() {
                    _config = _config.copyWith(size: size);
                  });
                }
              },
            );
          }).toList(),
        ),
        const SizedBox(height: 24),

        // Orientation
        Text(
          'Orientation',
          style: theme.textTheme.titleSmall?.copyWith(
            color: theme.colorScheme.primary,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: PosterOrientation.values.map((orientation) {
            final isSelected = _config.orientation == orientation;
            return ChoiceChip(
              label: Text(orientation.label),
              selected: isSelected,
              onSelected: (selected) {
                if (selected) {
                  setState(() {
                    _config = _config.copyWith(orientation: orientation);
                  });
                }
              },
            );
          }).toList(),
        ),
        const SizedBox(height: 24),

        // Style
        Text(
          'Style',
          style: theme.textTheme.titleSmall?.copyWith(
            color: theme.colorScheme.primary,
          ),
        ),
        const SizedBox(height: 8),
        ...PosterStyle.values.map((style) {
          final isSelected = _config.style == style;
          return ListTile(
            leading: Icon(
              isSelected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
              color: isSelected ? theme.colorScheme.primary : null,
            ),
            title: Text(style.label),
            subtitle: Text(style.description),
            contentPadding: EdgeInsets.zero,
            onTap: () {
              setState(() {
                _config = _config.copyWith(style: style);
              });
            },
          );
        }),
        const SizedBox(height: 24),

        // Title
        Text(
          'Title',
          style: theme.textTheme.titleSmall?.copyWith(
            color: theme.colorScheme.primary,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          decoration: const InputDecoration(
            hintText: 'Memory Atlas',
            border: OutlineInputBorder(),
          ),
          onChanged: (value) {
            _customTitle = value.isEmpty ? null : value;
            setState(() {
              _config = _config.copyWith(title: _customTitle);
            });
          },
        ),
        const SizedBox(height: 24),

        // Options
        Text(
          'Options',
          style: theme.textTheme.titleSmall?.copyWith(
            color: theme.colorScheme.primary,
          ),
        ),
        const SizedBox(height: 8),
        SwitchListTile(
          value: _config.showTitle,
          onChanged: (value) {
            setState(() {
              _config = _config.copyWith(showTitle: value);
            });
          },
          title: const Text('Show title'),
          contentPadding: EdgeInsets.zero,
        ),
        SwitchListTile(
          value: _config.showDateRange,
          onChanged: (value) {
            setState(() {
              _config = _config.copyWith(showDateRange: value);
            });
          },
          title: const Text('Show date range'),
          contentPadding: EdgeInsets.zero,
        ),
        SwitchListTile(
          value: _config.showEntryCount,
          onChanged: (value) {
            setState(() {
              _config = _config.copyWith(showEntryCount: value);
            });
          },
          title: const Text('Show memory count'),
          contentPadding: EdgeInsets.zero,
        ),
        const SizedBox(height: 32),
      ],
    );
  }

  Future<void> _showPreview() async {
    if (_entries == null || _entries!.isEmpty) return;

    final service = PdfPosterService();

    await Printing.layoutPdf(
      onLayout: (format) => service.generatePoster(_entries!, _config),
      name: 'Memory Atlas Poster',
      format: _config.pageFormat,
    );
  }

  Future<void> _exportPoster() async {
    if (_entries == null || _entries!.isEmpty) return;

    final service = PdfPosterService();

    // Show loading
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: Card(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 16),
                Text('Generating poster...'),
              ],
            ),
          ),
        ),
      ),
    );

    try {
      final pdfBytes = await service.generatePoster(_entries!, _config);

      if (!mounted) return;
      Navigator.pop(context); // Close loading dialog

      // Share the PDF
      await Printing.sharePdf(
        bytes: pdfBytes,
        filename: 'memory_atlas_poster.pdf',
      );
    } catch (e) {
      if (!mounted) return;
      Navigator.pop(context); // Close loading dialog

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to generate poster: $e')),
      );
    }
  }
}
