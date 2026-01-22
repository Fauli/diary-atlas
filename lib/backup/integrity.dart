import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

/// Handles integrity verification for backup files.
///
/// Computes and validates SHA-256 checksums to ensure data integrity.
class IntegrityChecker {
  IntegrityChecker._();

  /// Computes SHA-256 checksum of a file.
  static Future<String> computeFileChecksum(File file) async {
    final bytes = await file.readAsBytes();
    return computeBytesChecksum(bytes);
  }

  /// Computes SHA-256 checksum of bytes.
  static String computeBytesChecksum(List<int> bytes) {
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  /// Computes SHA-256 checksum of a string.
  static String computeStringChecksum(String content) {
    final bytes = utf8.encode(content);
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  /// Validates a file against an expected checksum.
  static Future<bool> validateFile(File file, String expectedChecksum) async {
    final actualChecksum = await computeFileChecksum(file);
    return actualChecksum == expectedChecksum;
  }

  /// Validates bytes against an expected checksum.
  static bool validateBytes(List<int> bytes, String expectedChecksum) {
    final actualChecksum = computeBytesChecksum(bytes);
    return actualChecksum == expectedChecksum;
  }
}

/// Result of validating a backup manifest.
class ValidationResult {
  final bool isValid;
  final List<String> errors;
  final List<String> warnings;
  final int validFileCount;
  final int totalFileCount;

  const ValidationResult({
    required this.isValid,
    required this.errors,
    required this.warnings,
    required this.validFileCount,
    required this.totalFileCount,
  });

  factory ValidationResult.success(int fileCount) {
    return ValidationResult(
      isValid: true,
      errors: const [],
      warnings: const [],
      validFileCount: fileCount,
      totalFileCount: fileCount,
    );
  }

  factory ValidationResult.failure(List<String> errors) {
    return ValidationResult(
      isValid: false,
      errors: errors,
      warnings: const [],
      validFileCount: 0,
      totalFileCount: 0,
    );
  }

  /// Human-readable summary.
  String get summary {
    if (isValid) {
      return 'Backup valid: $validFileCount files verified';
    }
    return 'Backup invalid: ${errors.length} errors';
  }
}

/// Manifest file format for backups.
class BackupManifest {
  final String appVersion;
  final int schemaVersion;
  final DateTime createdAt;
  final int entryCount;
  final int photoCount;
  final Map<String, String> checksums;

  const BackupManifest({
    required this.appVersion,
    required this.schemaVersion,
    required this.createdAt,
    required this.entryCount,
    required this.photoCount,
    required this.checksums,
  });

  /// Creates a manifest from JSON.
  factory BackupManifest.fromJson(Map<String, dynamic> json) {
    return BackupManifest(
      appVersion: json['appVersion'] as String,
      schemaVersion: json['schemaVersion'] as int,
      createdAt: DateTime.parse(json['createdAt'] as String),
      entryCount: json['entryCount'] as int,
      photoCount: json['photoCount'] as int,
      checksums: Map<String, String>.from(json['checksums'] as Map),
    );
  }

  /// Converts to JSON.
  Map<String, dynamic> toJson() {
    return {
      'appVersion': appVersion,
      'schemaVersion': schemaVersion,
      'createdAt': createdAt.toIso8601String(),
      'entryCount': entryCount,
      'photoCount': photoCount,
      'checksums': checksums,
    };
  }

  /// Converts to pretty-printed JSON string.
  String toJsonString() {
    return const JsonEncoder.withIndent('  ').convert(toJson());
  }

  /// Parses a manifest from JSON string.
  static BackupManifest parse(String jsonString) {
    final json = jsonDecode(jsonString) as Map<String, dynamic>;
    return BackupManifest.fromJson(json);
  }
}
