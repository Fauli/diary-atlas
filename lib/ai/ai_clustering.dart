import 'dart:math';

import '../domain/entry.dart';
import 'ai_settings.dart';
import 'embeddings.dart';

/// Result of AI clustering analysis.
class AiClusterResult {
  /// Suggested cluster ID for the entry.
  final String? suggestedClusterId;

  /// Similar entries (by ID) that influenced this suggestion.
  final List<String> similarEntries;

  /// Common themes/keywords found.
  final List<String> commonThemes;

  /// Confidence score (0.0 - 1.0).
  final double confidence;

  /// Human-readable explanation.
  final String explanation;

  const AiClusterResult({
    this.suggestedClusterId,
    this.similarEntries = const [],
    this.commonThemes = const [],
    this.confidence = 0.0,
    this.explanation = '',
  });

  /// Converts to GroupingExplanation for storage.
  GroupingExplanation toExplanation() {
    return GroupingExplanation(
      similarEntries: similarEntries,
      commonThemes: commonThemes,
      reason: explanation,
    );
  }
}

/// Service for AI-enhanced clustering.
///
/// Works alongside baseline clustering to provide better groupings
/// when AI is enabled. All AI suggestions can be overridden by the user.
class AiClusteringService {
  final AiSettingsService _settings;
  final EmbeddingService _embeddings;

  /// Minimum similarity threshold for considering entries as related.
  static const double similarityThreshold = 0.3;

  /// Minimum entries required to form a cluster.
  static const int minClusterSize = 2;

  /// Maximum similar entries to consider for explanation.
  static const int maxSimilarEntries = 5;

  AiClusteringService(this._settings, this._embeddings);

  /// Analyzes an entry and suggests a cluster based on AI embeddings.
  ///
  /// Returns null if AI is disabled or no good cluster found.
  Future<AiClusterResult?> analyzeEntry(
    Entry entry,
    List<Entry> allEntries,
  ) async {
    // Check if AI is enabled
    final mode = await _settings.getAiMode();
    if (mode == AiMode.off) return null;

    // Skip if entry has manual override
    if (entry.manualClusterOverride) return null;

    // Get or compute embedding for the entry
    final entryText = _getEntryText(entry);
    if (entryText.isEmpty) return null;

    final entryEmbedding = entry.embedding ??
        await _embeddings.computeEmbedding(entryText);
    if (entryEmbedding == null) return null;

    // Find similar entries
    final similarities = <String, double>{};
    for (final other in allEntries) {
      if (other.id == entry.id) continue;
      if (other.embedding == null) continue;

      final sim = EmbeddingService.cosineSimilarity(
        entryEmbedding,
        other.embedding!,
      );
      if (sim >= similarityThreshold) {
        similarities[other.id] = sim;
      }
    }

    if (similarities.isEmpty) {
      return const AiClusterResult(
        explanation: 'No similar entries found.',
      );
    }

    // Sort by similarity
    final sortedSimilar = similarities.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    // Get top similar entries
    final topSimilar = sortedSimilar.take(maxSimilarEntries).toList();
    final similarIds = topSimilar.map((e) => e.key).toList();

    // Find common themes (tags that appear in multiple similar entries)
    final tagCounts = <String, int>{};
    for (final tag in entry.tags) {
      tagCounts[tag] = (tagCounts[tag] ?? 0) + 1;
    }
    for (final similarId in similarIds) {
      final similarEntry = allEntries.firstWhere((e) => e.id == similarId);
      for (final tag in similarEntry.tags) {
        tagCounts[tag] = (tagCounts[tag] ?? 0) + 1;
      }
    }

    // Themes that appear in at least 2 entries
    final commonThemes = tagCounts.entries
        .where((e) => e.value >= 2)
        .map((e) => e.key)
        .take(5)
        .toList();

    // Find the most common cluster among similar entries
    final clusterCounts = <String, int>{};
    for (final similarId in similarIds) {
      final similarEntry = allEntries.firstWhere((e) => e.id == similarId);
      final clusterId = similarEntry.atlasPosition?.clusterId;
      if (clusterId != null) {
        clusterCounts[clusterId] = (clusterCounts[clusterId] ?? 0) + 1;
      }
    }

    String? suggestedCluster;
    if (clusterCounts.isNotEmpty) {
      suggestedCluster = clusterCounts.entries
          .reduce((a, b) => a.value >= b.value ? a : b)
          .key;
    }

    // Calculate confidence based on similarity scores
    final avgSimilarity = topSimilar.map((e) => e.value).reduce((a, b) => a + b) /
        topSimilar.length;
    final confidence = min(1.0, avgSimilarity * 1.5); // Scale up a bit

    // Generate explanation
    final explanation = _generateExplanation(
      similarCount: similarIds.length,
      themes: commonThemes,
      avgSimilarity: avgSimilarity,
    );

    return AiClusterResult(
      suggestedClusterId: suggestedCluster,
      similarEntries: similarIds,
      commonThemes: commonThemes,
      confidence: confidence,
      explanation: explanation,
    );
  }

  /// Computes embeddings for all entries that don't have them yet.
  ///
  /// Returns the number of embeddings computed.
  Future<int> computeMissingEmbeddings(List<Entry> entries) async {
    final mode = await _settings.getAiMode();
    if (mode == AiMode.off) return 0;

    // Build vocabulary from all entry text
    final corpus = entries.map(_getEntryText).where((t) => t.isNotEmpty).toList();
    _embeddings.buildVocabulary(corpus);

    int computed = 0;
    for (final entry in entries) {
      if (entry.embedding != null) continue;

      final text = _getEntryText(entry);
      if (text.isEmpty) continue;

      final embedding = await _embeddings.computeEmbedding(text);
      if (embedding != null) {
        computed++;
        // Note: The caller should save this embedding to the database
      }
    }

    return computed;
  }

  /// Generates a label for a cluster based on its entries.
  String generateClusterLabel(List<Entry> clusterEntries) {
    if (clusterEntries.isEmpty) return 'Empty';
    if (clusterEntries.length == 1) return 'Single';

    // Count tag occurrences
    final tagCounts = <String, int>{};
    for (final entry in clusterEntries) {
      for (final tag in entry.tags) {
        tagCounts[tag] = (tagCounts[tag] ?? 0) + 1;
      }
    }

    if (tagCounts.isEmpty) {
      // Fall back to mood-based label
      final avgValence = clusterEntries
              .map((e) => e.mood.valence)
              .reduce((a, b) => a + b) /
          clusterEntries.length;
      final avgArousal = clusterEntries
              .map((e) => e.mood.arousal)
              .reduce((a, b) => a + b) /
          clusterEntries.length;

      return _getMoodLabel(avgValence, avgArousal);
    }

    // Get top 2 tags
    final sortedTags = tagCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    if (sortedTags.length == 1) {
      return sortedTags.first.key;
    }

    return '${sortedTags[0].key} & ${sortedTags[1].key}';
  }

  /// Extracts searchable text from an entry.
  String _getEntryText(Entry entry) {
    final parts = <String>[];
    if (entry.title != null && entry.title!.isNotEmpty) {
      parts.add(entry.title!);
    }
    if (entry.body != null && entry.body!.isNotEmpty) {
      parts.add(entry.body!);
    }
    parts.addAll(entry.tags);
    return parts.join(' ');
  }

  /// Generates a human-readable explanation.
  String _generateExplanation({
    required int similarCount,
    required List<String> themes,
    required double avgSimilarity,
  }) {
    final parts = <String>[];

    if (similarCount > 0) {
      parts.add('Found $similarCount similar ${similarCount == 1 ? 'entry' : 'entries'}');
    }

    if (themes.isNotEmpty) {
      parts.add('Common themes: ${themes.join(', ')}');
    }

    if (avgSimilarity > 0.5) {
      parts.add('Strong match');
    } else if (avgSimilarity > 0.3) {
      parts.add('Moderate match');
    }

    return parts.isEmpty ? 'AI analysis complete' : '${parts.join('. ')}.';
  }

  /// Gets a mood-based label for a valence/arousal pair.
  String _getMoodLabel(double valence, double arousal) {
    if (valence > 0.3 && arousal > 0.3) return 'Excited';
    if (valence > 0.3 && arousal < -0.3) return 'Peaceful';
    if (valence < -0.3 && arousal > 0.3) return 'Anxious';
    if (valence < -0.3 && arousal < -0.3) return 'Melancholy';
    if (valence > 0.3) return 'Happy';
    if (valence < -0.3) return 'Sad';
    if (arousal > 0.3) return 'Energetic';
    if (arousal < -0.3) return 'Calm';
    return 'Neutral';
  }
}
