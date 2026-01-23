import 'package:flutter/painting.dart';

/// Color palette for atlas rendering based on mood.
///
/// Maps valence-arousal mood space to warm, intimate colors:
/// - Valence: cool lavender (negative) → warm coral/gold (positive)
/// - Arousal: desaturated/soft → saturated/vibrant
class AtlasPalette {
  final Color primary;
  final Color secondary;
  final Color accent;
  final Color background;
  final Color text;

  const AtlasPalette({
    required this.primary,
    required this.secondary,
    required this.accent,
    required this.background,
    required this.text,
  });

  /// Creates a palette from mood values.
  ///
  /// - valence: -1 (negative) to 1 (positive)
  /// - arousal: -1 (calm) to 1 (excited)
  factory AtlasPalette.fromMood(double valence, double arousal) {
    final hsl = _moodToHSL(valence, arousal);
    final primary = HSLColor.fromAHSL(1, hsl.hue, hsl.saturation, hsl.lightness).toColor();
    final secondary = HSLColor.fromAHSL(1, hsl.hue, hsl.saturation * 0.7, hsl.lightness + 0.1).toColor();
    final accent = HSLColor.fromAHSL(1, (hsl.hue + 30) % 360, hsl.saturation, hsl.lightness - 0.1).toColor();
    final background = HSLColor.fromAHSL(0.15, hsl.hue, hsl.saturation * 0.3, 0.95).toColor();
    final text = hsl.lightness > 0.5
        ? const Color(0xFF3D3835)  // Warm dark brown
        : const Color(0xFFF5EBE0); // Linen

    return AtlasPalette(
      primary: primary,
      secondary: secondary,
      accent: accent,
      background: background,
      text: text,
    );
  }

  /// Converts mood to HSL color values using warm palette.
  static ({double hue, double saturation, double lightness}) _moodToHSL(
    double valence,
    double arousal,
  ) {
    // Map valence to hue (warmer range):
    // -1 (negative) → 270 (lavender/purple)
    // 0 (neutral) → 40 (gold/amber)
    // 1 (positive) → 15 (coral/terra cotta)
    final hue = _mapRange(valence, -1, 1, 270, 15);

    // Map arousal to saturation:
    // -1 (calm) → 0.35 (muted, soft)
    // 1 (excited) → 0.7 (vibrant)
    final saturation = _mapRange(arousal, -1, 1, 0.35, 0.7);

    // Map arousal to lightness:
    // -1 (calm) → 0.65 (softer, lighter)
    // 1 (excited) → 0.5 (more vivid)
    final lightness = _mapRange(arousal, -1, 1, 0.65, 0.5);

    return (hue: hue, saturation: saturation, lightness: lightness);
  }

  static double _mapRange(double value, double inMin, double inMax, double outMin, double outMax) {
    return outMin + (value - inMin) * (outMax - outMin) / (inMax - inMin);
  }
}

/// Mood-based color utilities for atlas rendering.
class MoodColors {
  MoodColors._();

  /// Gets the primary color for a mood.
  static Color forMood(double valence, double arousal) {
    final palette = AtlasPalette.fromMood(valence, arousal);
    return palette.primary;
  }

  /// Gets a softer/background version of the mood color.
  static Color backgroundForMood(double valence, double arousal, {double opacity = 0.15}) {
    final palette = AtlasPalette.fromMood(valence, arousal);
    return palette.primary.withValues(alpha: opacity);
  }

  /// Gets the halo color for a node.
  static Color haloForMood(double valence, double arousal) {
    final hsl = AtlasPalette._moodToHSL(valence, arousal);
    return HSLColor.fromAHSL(0.6, hsl.hue, hsl.saturation * 0.9, hsl.lightness + 0.15).toColor();
  }

  /// Gets the region fill color for a cluster's average mood.
  /// Uses warm, parchment-like tones that feel like map islands.
  static Color regionFillForMood(double valence, double arousal) {
    final hsl = AtlasPalette._moodToHSL(valence, arousal);
    // Warmer, more saturated for visible islands
    return HSLColor.fromAHSL(
      1.0,
      (hsl.hue + 15).clamp(25, 55), // Shift toward warm yellows/oranges
      (hsl.saturation * 0.35).clamp(0.15, 0.35),
      0.92,
    ).toColor();
  }

  /// Gets the region border color for a cluster's average mood.
  static Color regionBorderForMood(double valence, double arousal) {
    final hsl = AtlasPalette._moodToHSL(valence, arousal);
    return HSLColor.fromAHSL(
      0.5,
      (hsl.hue + 10).clamp(20, 50), // Warm border
      (hsl.saturation * 0.55).clamp(0.25, 0.55),
      (hsl.lightness * 0.7).clamp(0.4, 0.55),
    ).toColor();
  }

  /// Gets a gradient stop color for region rendering.
  static Color regionGradientEndForMood(double valence, double arousal) {
    final hsl = AtlasPalette._moodToHSL(valence, arousal);
    return HSLColor.fromAHSL(
      0.08,
      hsl.hue,
      hsl.saturation * 0.3,
      0.92,
    ).toColor();
  }

  /// Applies age patina to a color (older = warmer, softer).
  static Color applyPatina(Color color, double ageFactor) {
    if (ageFactor <= 0) return color;

    final hsl = HSLColor.fromColor(color);
    // Age shifts colors warmer and slightly desaturated
    return hsl
        .withHue((hsl.hue + ageFactor * 15) % 360) // Shift toward warm
        .withSaturation((hsl.saturation * (1 - ageFactor * 0.3)).clamp(0.0, 1.0)) // Desaturate
        .withLightness((hsl.lightness + ageFactor * 0.05).clamp(0.0, 1.0)) // Slightly lighter
        .toColor();
  }

  /// Desaturates a color based on age (older = more desaturated).
  static Color ageDesaturate(Color color, Duration age, {Duration maxAge = const Duration(days: 365)}) {
    if (age.inDays <= 0) return color;

    final factor = (age.inDays / maxAge.inDays).clamp(0.0, 0.5);
    final hsl = HSLColor.fromColor(color);
    return hsl
        .withSaturation((hsl.saturation * (1 - factor)).clamp(0.0, 1.0))
        .withLightness((hsl.lightness + factor * 0.1).clamp(0.0, 1.0))
        .toColor();
  }

  /// Predefined mood quadrant colors (warm palette).
  static const Color happyExcited = Color(0xFFE07A5F);   // Terra cotta
  static const Color calmContent = Color(0xFF81B29A);    // Sage green
  static const Color sadMelancholy = Color(0xFFB8A9C9);  // Dusty lavender
  static const Color anxiousStressed = Color(0xFFD4A574); // Antique gold

  /// Gets quadrant color based on mood.
  static Color quadrantColor(double valence, double arousal) {
    if (valence >= 0 && arousal >= 0) return happyExcited;
    if (valence >= 0 && arousal < 0) return calmContent;
    if (valence < 0 && arousal >= 0) return anxiousStressed;
    return sadMelancholy;
  }
}
