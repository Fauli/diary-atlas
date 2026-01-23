import 'dart:math';

import 'ai_settings.dart';
import 'openai_service.dart';

/// Service for computing text embeddings.
///
/// Supports multiple modes:
/// - On-device: Uses TF-IDF based embeddings (privacy-first)
/// - Remote: Uses OpenAI's text-embedding-3-small model
class EmbeddingService {
  final AiSettingsService _settings;
  final OpenAiService _openAi;

  /// Vocabulary built from all entries (term -> index).
  final Map<String, int> _vocabulary = {};

  /// Document frequency for each term (how many entries contain it).
  final Map<String, int> _documentFrequency = {};

  /// Total number of documents in the corpus.
  int _totalDocuments = 0;

  /// Embedding dimension for on-device mode (TF-IDF).
  static const int onDeviceEmbeddingDimension = 128;

  /// Embedding dimension for remote mode (OpenAI).
  static int get remoteEmbeddingDimension => OpenAiService.embeddingDimension;

  EmbeddingService(this._settings, this._openAi);

  /// Computes an embedding for the given text.
  ///
  /// Returns a list of doubles representing the text in vector space.
  /// Returns null if AI is disabled.
  Future<List<double>?> computeEmbedding(String text) async {
    final mode = await _settings.getAiMode();

    switch (mode) {
      case AiMode.off:
        return null;
      case AiMode.onDevice:
        return _computeOnDeviceEmbedding(text);
      case AiMode.remote:
        return _computeRemoteEmbedding(text);
    }
  }

  /// Computes embeddings for multiple texts efficiently.
  Future<List<List<double>?>> computeEmbeddings(List<String> texts) async {
    final mode = await _settings.getAiMode();

    if (mode == AiMode.off) {
      return List.filled(texts.length, null);
    }

    return Future.wait(texts.map((t) => computeEmbedding(t)));
  }

  /// Builds the vocabulary from a corpus of texts.
  ///
  /// Should be called when initializing or when entries are added/removed.
  void buildVocabulary(List<String> corpus) {
    _vocabulary.clear();
    _documentFrequency.clear();
    _totalDocuments = corpus.length;

    // Count document frequency for each term
    final termSet = <String>{};
    for (final doc in corpus) {
      termSet.clear();
      for (final term in _tokenize(doc)) {
        if (!termSet.contains(term)) {
          termSet.add(term);
          _documentFrequency[term] = (_documentFrequency[term] ?? 0) + 1;
        }
      }
    }

    // Build vocabulary from most frequent terms (up to onDeviceEmbeddingDimension)
    final sortedTerms = _documentFrequency.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    // Filter out very common words (stop words) and very rare words
    final minDf = max(2, _totalDocuments ~/ 100); // At least 1% of docs
    final maxDf = _totalDocuments * 0.8; // At most 80% of docs

    int index = 0;
    for (final entry in sortedTerms) {
      if (index >= onDeviceEmbeddingDimension) break;
      if (entry.value >= minDf && entry.value <= maxDf) {
        _vocabulary[entry.key] = index++;
      }
    }

    // Fill remaining slots if needed
    for (final entry in sortedTerms) {
      if (index >= onDeviceEmbeddingDimension) break;
      if (!_vocabulary.containsKey(entry.key)) {
        _vocabulary[entry.key] = index++;
      }
    }
  }

  /// Updates vocabulary incrementally when a new entry is added.
  void updateVocabularyWithEntry(String text) {
    _totalDocuments++;
    final termSet = <String>{};
    for (final term in _tokenize(text)) {
      if (!termSet.contains(term)) {
        termSet.add(term);
        _documentFrequency[term] = (_documentFrequency[term] ?? 0) + 1;

        // Add new terms if vocabulary has space
        if (!_vocabulary.containsKey(term) &&
            _vocabulary.length < onDeviceEmbeddingDimension) {
          _vocabulary[term] = _vocabulary.length;
        }
      }
    }
  }

  /// Computes TF-IDF based embedding on-device.
  List<double> _computeOnDeviceEmbedding(String text) {
    final embedding = List<double>.filled(onDeviceEmbeddingDimension, 0.0);

    if (_vocabulary.isEmpty || _totalDocuments == 0) {
      // Return zero vector if vocabulary not built
      return embedding;
    }

    // Tokenize and count terms
    final termCounts = <String, int>{};
    final tokens = _tokenize(text);
    for (final token in tokens) {
      termCounts[token] = (termCounts[token] ?? 0) + 1;
    }

    // Compute TF-IDF for each term
    final maxTf = termCounts.values.fold(1, max);

    for (final entry in termCounts.entries) {
      final term = entry.key;
      final count = entry.value;

      if (_vocabulary.containsKey(term)) {
        final index = _vocabulary[term]!;
        final df = _documentFrequency[term] ?? 1;

        // Augmented term frequency (prevents bias towards long documents)
        final tf = 0.5 + 0.5 * (count / maxTf);

        // Inverse document frequency with smoothing
        final idf = log((_totalDocuments + 1) / (df + 1)) + 1;

        embedding[index] = tf * idf;
      }
    }

    // L2 normalize the embedding
    final norm = sqrt(embedding.fold(0.0, (sum, v) => sum + v * v));
    if (norm > 0) {
      for (int i = 0; i < embedding.length; i++) {
        embedding[i] /= norm;
      }
    }

    return embedding;
  }

  /// Computes embedding using OpenAI's API.
  Future<List<double>> _computeRemoteEmbedding(String text) async {
    // Check if API key is configured
    final hasKey = await _openAi.hasApiKey();
    if (!hasKey) {
      // Fall back to on-device if no API key
      return _computeOnDeviceEmbedding(text);
    }

    // Call OpenAI API
    final embedding = await _openAi.computeEmbedding(text);
    if (embedding == null || embedding.isEmpty) {
      // Fall back to on-device on API failure
      return _computeOnDeviceEmbedding(text);
    }

    return embedding;
  }

  /// Computes embeddings for multiple texts using OpenAI (batch API call).
  Future<List<List<double>>> computeRemoteEmbeddings(List<String> texts) async {
    final hasKey = await _openAi.hasApiKey();
    if (!hasKey) {
      // Fall back to on-device
      return texts.map(_computeOnDeviceEmbedding).toList();
    }

    final embeddings = await _openAi.computeEmbeddings(texts);
    if (embeddings.isEmpty) {
      // Fall back to on-device on API failure
      return texts.map(_computeOnDeviceEmbedding).toList();
    }

    return embeddings;
  }

  /// Tokenizes text into lowercase words.
  List<String> _tokenize(String text) {
    return text
        .toLowerCase()
        .replaceAll(RegExp(r'[^\w\s]'), ' ')
        .split(RegExp(r'\s+'))
        .where((w) => w.length > 2) // Skip very short words
        .toList();
  }

  /// Computes cosine similarity between two embeddings.
  static double cosineSimilarity(List<double> a, List<double> b) {
    if (a.length != b.length) return 0.0;

    double dotProduct = 0.0;
    double normA = 0.0;
    double normB = 0.0;

    for (int i = 0; i < a.length; i++) {
      dotProduct += a[i] * b[i];
      normA += a[i] * a[i];
      normB += b[i] * b[i];
    }

    if (normA == 0 || normB == 0) return 0.0;
    return dotProduct / (sqrt(normA) * sqrt(normB));
  }

  /// Finds the most similar entries to a given embedding.
  ///
  /// Returns indices sorted by similarity (most similar first).
  static List<int> findMostSimilar(
    List<double> target,
    List<List<double>> embeddings, {
    int topK = 10,
    double minSimilarity = 0.0,
  }) {
    final similarities = <int, double>{};

    for (int i = 0; i < embeddings.length; i++) {
      final sim = cosineSimilarity(target, embeddings[i]);
      if (sim >= minSimilarity) {
        similarities[i] = sim;
      }
    }

    final sorted = similarities.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return sorted.take(topK).map((e) => e.key).toList();
  }

  /// Gets the vocabulary size.
  int get vocabularySize => _vocabulary.length;

  /// Gets the corpus size.
  int get corpusSize => _totalDocuments;
}

/// Serialization helpers for embeddings.
extension EmbeddingSerializer on List<double> {
  /// Converts embedding to a compact string format.
  String toEmbeddingString() {
    return map((v) => v.toStringAsFixed(6)).join(',');
  }
}

/// Deserialization helper.
List<double>? parseEmbeddingString(String? str) {
  if (str == null || str.isEmpty) return null;
  try {
    return str.split(',').map((s) => double.parse(s)).toList();
  } catch (_) {
    return null;
  }
}
