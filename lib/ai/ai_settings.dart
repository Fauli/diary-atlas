import 'package:shared_preferences/shared_preferences.dart';

/// AI processing mode options.
enum AiMode {
  /// AI features completely disabled; uses baseline clustering only.
  off,

  /// AI processing runs on-device only (privacy-first).
  onDevice,

  /// AI processing can use remote services (requires explicit consent).
  remote,
}

/// Extension to convert AiMode to/from string for storage.
extension AiModeExtension on AiMode {
  String get key {
    switch (this) {
      case AiMode.off:
        return 'off';
      case AiMode.onDevice:
        return 'on_device';
      case AiMode.remote:
        return 'remote';
    }
  }

  static AiMode fromKey(String? key) {
    switch (key) {
      case 'on_device':
        return AiMode.onDevice;
      case 'remote':
        return AiMode.remote;
      default:
        return AiMode.off;
    }
  }

  String get displayName {
    switch (this) {
      case AiMode.off:
        return 'Off';
      case AiMode.onDevice:
        return 'On-device';
      case AiMode.remote:
        return 'Remote';
    }
  }

  String get description {
    switch (this) {
      case AiMode.off:
        return 'Uses mood and tags for clustering. No AI processing.';
      case AiMode.onDevice:
        return 'AI runs locally on your device. Your data never leaves.';
      case AiMode.remote:
        return 'Uses cloud AI for better grouping. Data is sent securely.';
    }
  }
}

/// Service for managing AI-related settings.
///
/// All AI features are opt-in and disabled by default.
class AiSettingsService {
  static const String _aiModeKey = 'ai_mode';
  static const String _aiConsentKey = 'ai_remote_consent';
  static const String _aiConsentDateKey = 'ai_remote_consent_date';

  /// Gets the current AI mode.
  Future<AiMode> getAiMode() async {
    final prefs = await SharedPreferences.getInstance();
    final key = prefs.getString(_aiModeKey);
    return AiModeExtension.fromKey(key);
  }

  /// Sets the AI mode.
  ///
  /// If setting to [AiMode.remote], requires explicit consent first.
  Future<bool> setAiMode(AiMode mode) async {
    // Remote mode requires consent
    if (mode == AiMode.remote) {
      final hasConsent = await hasRemoteConsent();
      if (!hasConsent) {
        return false;
      }
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_aiModeKey, mode.key);
    return true;
  }

  /// Checks if AI features are enabled (any mode except off).
  Future<bool> isAiEnabled() async {
    final mode = await getAiMode();
    return mode != AiMode.off;
  }

  /// Records user consent for remote AI processing.
  Future<void> recordRemoteConsent() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_aiConsentKey, true);
    await prefs.setString(_aiConsentDateKey, DateTime.now().toIso8601String());
  }

  /// Revokes consent for remote AI processing.
  ///
  /// Also switches mode to on-device if currently using remote.
  Future<void> revokeRemoteConsent() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_aiConsentKey, false);
    await prefs.remove(_aiConsentDateKey);

    // If currently using remote, switch to on-device
    final currentMode = await getAiMode();
    if (currentMode == AiMode.remote) {
      await prefs.setString(_aiModeKey, AiMode.onDevice.key);
    }
  }

  /// Checks if user has consented to remote AI processing.
  Future<bool> hasRemoteConsent() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_aiConsentKey) ?? false;
  }

  /// Gets the date when remote consent was given.
  Future<DateTime?> getRemoteConsentDate() async {
    final prefs = await SharedPreferences.getInstance();
    final dateStr = prefs.getString(_aiConsentDateKey);
    if (dateStr == null) return null;
    return DateTime.tryParse(dateStr);
  }

  /// Completely disables AI and clears all AI-related preferences.
  Future<void> disableAllAi() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_aiModeKey, AiMode.off.key);
    // Note: We don't clear consent here; user can re-enable later
  }
}
