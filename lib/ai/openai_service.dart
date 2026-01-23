import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// Service for interacting with OpenAI's API.
///
/// Handles embeddings generation using OpenAI's text-embedding models.
/// API key is stored securely in SharedPreferences.
class OpenAiService {
  static const String _apiKeyKey = 'openai_api_key';
  static const String _baseUrl = 'https://api.openai.com/v1';

  /// The embedding model to use.
  /// text-embedding-3-small is cost-effective and performant.
  static const String embeddingModel = 'text-embedding-3-small';

  /// Dimension for embeddings (text-embedding-3-small supports up to 1536).
  /// Using 256 for efficiency while maintaining quality.
  static const int embeddingDimension = 256;

  final http.Client _client;

  OpenAiService({http.Client? client}) : _client = client ?? http.Client();

  /// Stores the API key securely.
  Future<void> setApiKey(String apiKey) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_apiKeyKey, apiKey);
  }

  /// Retrieves the stored API key.
  Future<String?> getApiKey() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_apiKeyKey);
  }

  /// Removes the stored API key.
  Future<void> clearApiKey() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_apiKeyKey);
  }

  /// Checks if an API key is configured.
  Future<bool> hasApiKey() async {
    final key = await getApiKey();
    return key != null && key.isNotEmpty;
  }

  /// Validates the API key by making a test request.
  Future<ApiKeyValidationResult> validateApiKey(String apiKey) async {
    try {
      final response = await _client.post(
        Uri.parse('$_baseUrl/embeddings'),
        headers: {
          'Authorization': 'Bearer $apiKey',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'input': 'test',
          'model': embeddingModel,
          'dimensions': embeddingDimension,
        }),
      );

      if (response.statusCode == 200) {
        return ApiKeyValidationResult.valid;
      } else if (response.statusCode == 401) {
        return ApiKeyValidationResult.invalid;
      } else if (response.statusCode == 429) {
        return ApiKeyValidationResult.rateLimited;
      } else {
        return ApiKeyValidationResult.error;
      }
    } catch (e) {
      return ApiKeyValidationResult.networkError;
    }
  }

  /// Computes an embedding for a single text.
  ///
  /// Returns null if the API call fails.
  Future<List<double>?> computeEmbedding(String text) async {
    final results = await computeEmbeddings([text]);
    return results.isNotEmpty ? results.first : null;
  }

  /// Computes embeddings for multiple texts in a single API call.
  ///
  /// More efficient than calling computeEmbedding multiple times.
  /// Returns empty list on failure.
  Future<List<List<double>>> computeEmbeddings(List<String> texts) async {
    if (texts.isEmpty) return [];

    final apiKey = await getApiKey();
    if (apiKey == null || apiKey.isEmpty) {
      return [];
    }

    try {
      // OpenAI has a limit of 2048 texts per request, batch if needed
      const batchSize = 100;
      final allEmbeddings = <List<double>>[];

      for (var i = 0; i < texts.length; i += batchSize) {
        final batch = texts.skip(i).take(batchSize).toList();
        final batchEmbeddings = await _fetchEmbeddings(batch, apiKey);
        allEmbeddings.addAll(batchEmbeddings);
      }

      return allEmbeddings;
    } catch (e) {
      // Log error but don't crash
      return [];
    }
  }

  Future<List<List<double>>> _fetchEmbeddings(
    List<String> texts,
    String apiKey,
  ) async {
    // Truncate very long texts to avoid token limits
    final truncatedTexts = texts.map((t) => _truncateText(t, 8000)).toList();

    final response = await _client.post(
      Uri.parse('$_baseUrl/embeddings'),
      headers: {
        'Authorization': 'Bearer $apiKey',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'input': truncatedTexts,
        'model': embeddingModel,
        'dimensions': embeddingDimension,
      }),
    );

    if (response.statusCode != 200) {
      final error = jsonDecode(response.body);
      throw OpenAiException(
        'API error: ${error['error']?['message'] ?? response.statusCode}',
        response.statusCode,
      );
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;

    // Sort by index to maintain order
    final sorted = List<List<double>>.filled(texts.length, []);
    for (var i = 0; i < (data['data'] as List).length; i++) {
      final item = (data['data'] as List)[i];
      final index = item['index'] as int;
      sorted[index] = (item['embedding'] as List)
          .cast<num>()
          .map((n) => n.toDouble())
          .toList();
    }

    return sorted;
  }

  /// Truncates text to approximately the given character count.
  String _truncateText(String text, int maxChars) {
    if (text.length <= maxChars) return text;
    return text.substring(0, maxChars);
  }

  /// Disposes the HTTP client.
  void dispose() {
    _client.close();
  }
}

/// Result of API key validation.
enum ApiKeyValidationResult {
  valid,
  invalid,
  rateLimited,
  networkError,
  error,
}

/// Extension for user-friendly messages.
extension ApiKeyValidationResultExtension on ApiKeyValidationResult {
  String get message {
    switch (this) {
      case ApiKeyValidationResult.valid:
        return 'API key is valid';
      case ApiKeyValidationResult.invalid:
        return 'Invalid API key';
      case ApiKeyValidationResult.rateLimited:
        return 'Rate limited - try again later';
      case ApiKeyValidationResult.networkError:
        return 'Network error - check your connection';
      case ApiKeyValidationResult.error:
        return 'Unknown error occurred';
    }
  }

  bool get isValid => this == ApiKeyValidationResult.valid;
}

/// Exception for OpenAI API errors.
class OpenAiException implements Exception {
  final String message;
  final int statusCode;

  OpenAiException(this.message, this.statusCode);

  @override
  String toString() => 'OpenAiException: $message (status: $statusCode)';
}
