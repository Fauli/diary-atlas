import 'dart:math' as math;
import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../atlas/palettes.dart';
import '../domain/entry.dart';

/// Paper size options for poster export.
enum PosterSize {
  a4('A4', PdfPageFormat.a4),
  a3('A3', PdfPageFormat.a3),
  letter('Letter', PdfPageFormat.letter),
  tabloid('Tabloid', PdfPageFormat.legal);

  final String label;
  final PdfPageFormat format;

  const PosterSize(this.label, this.format);
}

/// Orientation for the poster.
enum PosterOrientation {
  portrait('Portrait'),
  landscape('Landscape');

  final String label;

  const PosterOrientation(this.label);
}

/// Style options for the poster.
enum PosterStyle {
  colorful('Colorful', 'Full mood colors'),
  minimal('Minimal', 'Clean black & white'),
  warm('Warm', 'Sepia-toned vintage');

  final String label;
  final String description;

  const PosterStyle(this.label, this.description);
}

/// Configuration for poster generation.
class PosterConfig {
  final PosterSize size;
  final PosterOrientation orientation;
  final PosterStyle style;
  final String? title;
  final bool showTitle;
  final bool showDateRange;
  final bool showEntryCount;
  final bool showMonthLabels;

  const PosterConfig({
    this.size = PosterSize.a4,
    this.orientation = PosterOrientation.portrait,
    this.style = PosterStyle.colorful,
    this.title,
    this.showTitle = true,
    this.showDateRange = true,
    this.showEntryCount = true,
    this.showMonthLabels = true,
  });

  PdfPageFormat get pageFormat {
    final format = size.format;
    return orientation == PosterOrientation.landscape
        ? PdfPageFormat(format.height, format.width)
        : format;
  }

  PosterConfig copyWith({
    PosterSize? size,
    PosterOrientation? orientation,
    PosterStyle? style,
    String? title,
    bool? showTitle,
    bool? showDateRange,
    bool? showEntryCount,
    bool? showMonthLabels,
  }) {
    return PosterConfig(
      size: size ?? this.size,
      orientation: orientation ?? this.orientation,
      style: style ?? this.style,
      title: title ?? this.title,
      showTitle: showTitle ?? this.showTitle,
      showDateRange: showDateRange ?? this.showDateRange,
      showEntryCount: showEntryCount ?? this.showEntryCount,
      showMonthLabels: showMonthLabels ?? this.showMonthLabels,
    );
  }
}

/// Service for generating PDF poster exports of the atlas.
class PdfPosterService {
  PdfPosterService();

  /// Generates a PDF poster from the given entries.
  Future<Uint8List> generatePoster(
    List<Entry> entries,
    PosterConfig config,
  ) async {
    final pdf = pw.Document();
    final pageFormat = config.pageFormat;

    // Calculate date range
    DateTime? minDate;
    DateTime? maxDate;
    for (final entry in entries) {
      if (minDate == null || entry.occurredAt.isBefore(minDate)) {
        minDate = entry.occurredAt;
      }
      if (maxDate == null || entry.occurredAt.isAfter(maxDate)) {
        maxDate = entry.occurredAt;
      }
    }

    pdf.addPage(
      pw.Page(
        pageFormat: pageFormat,
        margin: const pw.EdgeInsets.all(40),
        build: (context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              // Header
              if (config.showTitle || config.showDateRange)
                _buildHeader(config, minDate, maxDate, entries.length),

              pw.SizedBox(height: 20),

              // Main atlas visualization
              pw.Expanded(
                child: pw.CustomPaint(
                  painter: (canvas, size) {
                    _paintAtlas(canvas, size, entries, config);
                  },
                ),
              ),

              pw.SizedBox(height: 20),

              // Footer
              _buildFooter(config, entries.length),
            ],
          );
        },
      ),
    );

    return pdf.save();
  }

  pw.Widget _buildHeader(
    PosterConfig config,
    DateTime? minDate,
    DateTime? maxDate,
    int entryCount,
  ) {
    final titleColor = _getTitleColor(config.style);

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.center,
      children: [
        if (config.showTitle)
          pw.Text(
            config.title ?? 'Memory Atlas',
            style: pw.TextStyle(
              fontSize: 28,
              fontWeight: pw.FontWeight.bold,
              color: titleColor,
              letterSpacing: 2,
            ),
          ),
        if (config.showDateRange && minDate != null && maxDate != null) ...[
          pw.SizedBox(height: 8),
          pw.Text(
            '${_formatDate(minDate)} - ${_formatDate(maxDate)}',
            style: pw.TextStyle(
              fontSize: 12,
              color: PdfColor.fromInt(0xFF666666),
              letterSpacing: 1,
            ),
          ),
        ],
      ],
    );
  }

  pw.Widget _buildFooter(PosterConfig config, int entryCount) {
    if (!config.showEntryCount) return pw.SizedBox.shrink();

    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.center,
      children: [
        pw.Text(
          '$entryCount ${entryCount == 1 ? 'memory' : 'memories'}',
          style: pw.TextStyle(
            fontSize: 10,
            color: PdfColor.fromInt(0xFF888888),
            fontStyle: pw.FontStyle.italic,
          ),
        ),
      ],
    );
  }

  void _paintAtlas(
    PdfGraphics canvas,
    PdfPoint size,
    List<Entry> entries,
    PosterConfig config,
  ) {
    if (entries.isEmpty) return;

    final width = size.x;
    final height = size.y;
    final centerX = width / 2;
    final centerY = height / 2;

    // Sort entries by date
    final sortedEntries = entries.toList()
      ..sort((a, b) => a.occurredAt.compareTo(b.occurredAt));

    // Calculate positions using spiral layout
    final positions = <Entry, PdfPoint>{};
    final maxRadius = math.min(width, height) * 0.42;
    final minRadius = maxRadius * 0.15;

    // Find date range for normalization
    final firstDate = sortedEntries.first.occurredAt;
    final lastDate = sortedEntries.last.occurredAt;
    final totalDays = lastDate.difference(firstDate).inDays.clamp(1, 99999);

    for (final entry in sortedEntries) {
      final dayOffset = entry.occurredAt.difference(firstDate).inDays;
      final progress = totalDays > 0 ? dayOffset / totalDays : 0.5;

      // Spiral positioning
      final angle = progress * 2.5 * math.pi * 2 - math.pi / 2;
      final radius = minRadius + (maxRadius - minRadius) * progress;

      final x = centerX + math.cos(angle) * radius;
      final y = centerY + math.sin(angle) * radius;

      positions[entry] = PdfPoint(x, y);
    }

    // Draw connections between consecutive entries
    _drawConnections(canvas, sortedEntries, positions, config);

    // Draw month labels if enabled
    if (config.showMonthLabels) {
      _drawMonthLabels(canvas, centerX, centerY, minRadius, maxRadius,
          firstDate, lastDate, config);
    }

    // Draw nodes
    for (final entry in sortedEntries) {
      final pos = positions[entry]!;
      _drawNode(canvas, pos.x, pos.y, entry, config);
    }
  }

  void _drawConnections(
    PdfGraphics canvas,
    List<Entry> sortedEntries,
    Map<Entry, PdfPoint> positions,
    PosterConfig config,
  ) {
    if (sortedEntries.length < 2) return;

    final lineColor = _getLineColor(config.style);

    canvas.setStrokeColor(lineColor);
    canvas.setLineWidth(0.5);

    for (int i = 0; i < sortedEntries.length - 1; i++) {
      final current = sortedEntries[i];
      final next = sortedEntries[i + 1];

      // Skip if gap is too large (more than 14 days)
      final gap = next.occurredAt.difference(current.occurredAt).inDays;
      if (gap > 14) continue;

      final p1 = positions[current]!;
      final p2 = positions[next]!;

      canvas.drawLine(p1.x, p1.y, p2.x, p2.y);
      canvas.strokePath();
    }
  }

  void _drawMonthLabels(
    PdfGraphics canvas,
    double centerX,
    double centerY,
    double minRadius,
    double maxRadius,
    DateTime firstDate,
    DateTime lastDate,
    PosterConfig config,
  ) {
    final labelColor = _getLabelColor(config.style);
    final totalDays = lastDate.difference(firstDate).inDays.clamp(1, 99999);

    // Draw labels for months that fall within the date range
    var currentDate = DateTime(firstDate.year, firstDate.month, 15);
    while (currentDate.isBefore(lastDate.add(const Duration(days: 30)))) {
      final dayOffset = currentDate.difference(firstDate).inDays;
      if (dayOffset >= 0 && dayOffset <= totalDays) {
        final progress = dayOffset / totalDays;
        final angle = progress * 2.5 * math.pi * 2 - math.pi / 2;
        final radius = minRadius + (maxRadius - minRadius) * progress + 25;

        final x = centerX + math.cos(angle) * radius;
        final y = centerY + math.sin(angle) * radius;

        canvas.setFillColor(labelColor);
        // Note: PDF canvas doesn't have direct text drawing in CustomPaint
        // We'll draw a small marker instead
        canvas.drawEllipse(x, y, 2, 2);
        canvas.fillPath();
      }

      // Move to next month
      currentDate = DateTime(currentDate.year, currentDate.month + 1, 15);
    }
  }

  void _drawNode(
    PdfGraphics canvas,
    double x,
    double y,
    Entry entry,
    PosterConfig config,
  ) {
    // Node size based on content
    double radius = 4;
    if (entry.body != null && entry.body!.length > 100) radius += 1;
    if (entry.hasPhotos) radius += 1;
    if (entry.title != null) radius += 0.5;

    // Get colors based on style
    final fillColor = _getNodeFillColor(entry.mood, config.style);
    final strokeColor = _getNodeStrokeColor(entry.mood, config.style);

    // Draw outer glow/halo
    canvas.setFillColor(fillColor.shade(0.7));
    canvas.drawEllipse(x, y, radius * 1.8, radius * 1.8);
    canvas.fillPath();

    // Draw main node
    canvas.setFillColor(fillColor);
    canvas.drawEllipse(x, y, radius, radius);
    canvas.fillPath();

    // Draw border
    canvas.setStrokeColor(strokeColor);
    canvas.setLineWidth(0.5);
    canvas.drawEllipse(x, y, radius, radius);
    canvas.strokePath();

    // Photo indicator
    if (entry.hasPhotos) {
      final indicatorColor = config.style == PosterStyle.minimal
          ? PdfColor.fromInt(0xFF333333)
          : PdfColor.fromInt(0xFFE07A5F);
      canvas.setFillColor(indicatorColor);
      canvas.drawEllipse(x + radius * 0.6, y - radius * 0.6, radius * 0.3, radius * 0.3);
      canvas.fillPath();
    }
  }

  PdfColor _getNodeFillColor(Mood mood, PosterStyle style) {
    switch (style) {
      case PosterStyle.colorful:
        final color = MoodColors.forMood(mood.valence, mood.arousal);
        return PdfColor.fromInt(color.toARGB32());
      case PosterStyle.minimal:
        final brightness = ((mood.valence + 1) / 2 * 0.4 + 0.3);
        final gray = (brightness * 255).round();
        return PdfColor.fromInt(0xFF000000 | (gray << 16) | (gray << 8) | gray);
      case PosterStyle.warm:
        // Sepia tones
        final warmth = (mood.valence + 1) / 2;
        final r = (180 + warmth * 50).round().clamp(0, 255);
        final g = (140 + warmth * 40).round().clamp(0, 255);
        final b = (100 + warmth * 30).round().clamp(0, 255);
        return PdfColor.fromInt(0xFF000000 | (r << 16) | (g << 8) | b);
    }
  }

  PdfColor _getNodeStrokeColor(Mood mood, PosterStyle style) {
    switch (style) {
      case PosterStyle.colorful:
        final color = MoodColors.forMood(mood.valence, mood.arousal);
        // Darker version using component accessors
        final r = (color.r * 255 * 0.7).round();
        final g = (color.g * 255 * 0.7).round();
        final b = (color.b * 255 * 0.7).round();
        return PdfColor.fromInt(0xFF000000 | (r << 16) | (g << 8) | b);
      case PosterStyle.minimal:
        return PdfColor.fromInt(0xFF333333);
      case PosterStyle.warm:
        return PdfColor.fromInt(0xFF8B7355);
    }
  }

  PdfColor _getTitleColor(PosterStyle style) {
    switch (style) {
      case PosterStyle.colorful:
        return PdfColor.fromInt(0xFF264653);
      case PosterStyle.minimal:
        return PdfColor.fromInt(0xFF000000);
      case PosterStyle.warm:
        return PdfColor.fromInt(0xFF5D4E37);
    }
  }

  PdfColor _getLineColor(PosterStyle style) {
    switch (style) {
      case PosterStyle.colorful:
        return PdfColor.fromInt(0x40264653);
      case PosterStyle.minimal:
        return PdfColor.fromInt(0x30000000);
      case PosterStyle.warm:
        return PdfColor.fromInt(0x408B7355);
    }
  }

  PdfColor _getLabelColor(PosterStyle style) {
    switch (style) {
      case PosterStyle.colorful:
        return PdfColor.fromInt(0xFF666666);
      case PosterStyle.minimal:
        return PdfColor.fromInt(0xFF888888);
      case PosterStyle.warm:
        return PdfColor.fromInt(0xFF8B7355);
    }
  }

  String _formatDate(DateTime date) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
                    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${months[date.month - 1]} ${date.year}';
  }
}
