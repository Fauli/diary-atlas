import 'package:flutter/services.dart';

/// Service for interacting with Android's Storage Access Framework (SAF).
/// Allows writing files to user-selected directories with persistent permissions.
class SafService {
  static const _channel = MethodChannel('com.memoryatlas.diary_atlas/saf');

  /// Copies a file to a SAF directory.
  ///
  /// [sourcePath] - The path to the source file (in app's internal storage)
  /// [treeUri] - The SAF tree URI from directory picker
  /// [fileName] - The target file name
  ///
  /// Returns true if successful, throws on failure.
  static Future<bool> copyFileToSaf({
    required String sourcePath,
    required String treeUri,
    required String fileName,
  }) async {
    try {
      final result = await _channel.invokeMethod<bool>('copyFileToSaf', {
        'sourcePath': sourcePath,
        'treeUri': treeUri,
        'fileName': fileName,
      });
      return result ?? false;
    } on PlatformException catch (e) {
      throw Exception('Failed to copy file: ${e.message}');
    }
  }

  /// Checks if we have persistent access to the given tree URI.
  static Future<bool> hasAccessToUri(String treeUri) async {
    try {
      final result = await _channel.invokeMethod<bool>('checkSafAccess', {
        'treeUri': treeUri,
      });
      return result ?? false;
    } on PlatformException {
      return false;
    }
  }
}
