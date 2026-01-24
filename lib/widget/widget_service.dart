import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';

import '../data/repositories/entry_repository.dart';
import '../domain/entry.dart';

/// Service for updating the home screen widget with random memories.
class WidgetService {
  final EntryRepository _repository;

  /// Android widget provider name.
  static const String androidWidgetName = 'MemoryWidgetProvider';

  /// iOS widget kind.
  static const String iOSWidgetKind = 'MemoryWidget';

  /// App group ID for iOS widget data sharing.
  static const String appGroupId = 'group.com.memoryatlas.diaryatlas';

  WidgetService(this._repository);

  /// Updates the home screen widget with a random public entry.
  /// The widget rotates to a new random memory every hour.
  Future<void> updateWidget() async {
    try {
      // Get all public (non-personal) entries
      final entries = await _repository.getPublicEntries();

      if (entries.isEmpty) {
        // No entries - show empty state
        await HomeWidget.saveWidgetData<String>('entries', '[]');
        await HomeWidget.saveWidgetData<String>('hasEntries', 'false');
        await HomeWidget.saveWidgetData<String>('memoryTitle', 'No memories yet');
        await HomeWidget.saveWidgetData<String>('memoryDate', '');
        await HomeWidget.saveWidgetData<String>('memoryBody', '');
        await HomeWidget.saveWidgetData<String>('memoryMoodColor', '#81B29A');
        await HomeWidget.saveWidgetData<String>('memoryPhotoPath', '');
        await HomeWidget.saveWidgetData<int>('entryCount', 0);
      } else {
        // Pick a random entry based on current hour (changes hourly)
        final hourSeed = DateTime.now().millisecondsSinceEpoch ~/ (1000 * 60 * 60);
        final random = Random(hourSeed);
        final randomEntry = entries[random.nextInt(entries.length)];

        // Store all entries for widget to pick from (up to 50 for variety)
        final widgetEntries = entries.take(50).map((e) => _entryToWidgetData(e)).toList();

        await HomeWidget.saveWidgetData<String>('entries', jsonEncode(widgetEntries));
        await HomeWidget.saveWidgetData<String>('hasEntries', 'true');
        await HomeWidget.saveWidgetData<String>(
          'memoryTitle',
          randomEntry.title ?? _formatDate(randomEntry.occurredAt),
        );
        await HomeWidget.saveWidgetData<String>(
          'memoryDate',
          _formatDateFull(randomEntry.occurredAt),
        );
        await HomeWidget.saveWidgetData<String>(
          'memoryMoodColor',
          _moodToHexColor(randomEntry.mood),
        );
        await HomeWidget.saveWidgetData<int>('entryCount', entries.length);
        await HomeWidget.saveWidgetData<String>(
          'memoryBody',
          _truncateBody(randomEntry.body),
        );

        // Pass the photo path if available (use thumbnail for better performance)
        if (randomEntry.photos.isNotEmpty) {
          await HomeWidget.saveWidgetData<String>(
            'memoryPhotoPath',
            randomEntry.photos.first.path, // Use full photo for better quality
          );
        } else {
          await HomeWidget.saveWidgetData<String>('memoryPhotoPath', '');
        }
      }

      // Request widget update
      await HomeWidget.updateWidget(
        androidName: androidWidgetName,
        iOSName: iOSWidgetKind,
      );
    } catch (e) {
      debugPrint('Failed to update widget: $e');
    }
  }

  /// Converts an entry to a map for widget display.
  Map<String, dynamic> _entryToWidgetData(Entry entry) {
    return {
      'id': entry.id,
      'title': entry.title ?? _formatDate(entry.occurredAt),
      'date': _formatDateFull(entry.occurredAt),
      'moodColor': _moodToHexColor(entry.mood),
      'hasPhotos': entry.hasPhotos,
      'bodyPreview': _truncateBody(entry.body),
      'photoPath': entry.photos.isNotEmpty ? entry.photos.first.path : null,
    };
  }

  /// Formats a date for relative display.
  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);

    if (diff.inDays == 0) {
      return 'Today';
    } else if (diff.inDays == 1) {
      return 'Yesterday';
    } else if (diff.inDays < 7) {
      return '${diff.inDays} days ago';
    } else {
      final months = [
        'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
        'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
      ];
      return '${months[date.month - 1]} ${date.day}';
    }
  }

  /// Formats a date with year for older memories.
  String _formatDateFull(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);
    final months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];

    if (diff.inDays == 0) {
      return 'Today';
    } else if (diff.inDays == 1) {
      return 'Yesterday';
    } else if (diff.inDays < 7) {
      return '${diff.inDays} days ago';
    } else if (date.year == now.year) {
      return '${months[date.month - 1]} ${date.day}';
    } else {
      return '${months[date.month - 1]} ${date.day}, ${date.year}';
    }
  }

  /// Converts mood to a hex color string.
  String _moodToHexColor(Mood mood) {
    // Simplified mood color mapping
    if (mood.valence >= 0.3) {
      return '#E07A5F'; // Terra cotta - joy
    } else if (mood.valence >= 0) {
      return '#81B29A'; // Sage - calm positive
    } else if (mood.valence >= -0.3) {
      return '#D4A574'; // Gold - neutral
    } else {
      return '#B8A9C9'; // Lavender - melancholy
    }
  }

  /// Truncates body text for preview.
  String _truncateBody(String? body) {
    if (body == null || body.isEmpty) return '';
    if (body.length <= 100) return body;
    return '${body.substring(0, 97)}...';
  }

  /// Registers the widget click handler.
  static Future<void> registerInteractivity() async {
    // Set the app group for iOS
    await HomeWidget.setAppGroupId(appGroupId);

    // Register callback for widget clicks
    HomeWidget.widgetClicked.listen((uri) {
      if (uri != null) {
        _handleWidgetClick(uri);
      }
    });
  }

  /// Handles widget click events.
  static void _handleWidgetClick(Uri uri) {
    // The URI can contain entry ID for deep linking
    // For now, just opens the app
    debugPrint('Widget clicked: $uri');
  }
}
