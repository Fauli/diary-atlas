import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../domain/entry.dart' show Mood;

/// Memory Atlas Diary theme.
///
/// Designed for calm, beautiful aesthetics with mood-aware colors.
/// Typography: Playfair Display (headings), Lora (body), DM Sans (UI labels).
/// Colors: Warm amber/coral palette for an intimate, treasured journal feel.
class AppTheme {
  AppTheme._();

  // Warm brand colors - terra cotta and sage palette
  static const Color _primaryLight = Color(0xFFE07A5F); // Terra cotta
  static const Color _primaryDark = Color(0xFFE8927A); // Lighter terra cotta

  // Semantic mood colors (warmer tones)
  static const Color moodHappy = Color(0xFFE07A5F); // Terra cotta
  static const Color moodCalm = Color(0xFF81B29A); // Sage green
  static const Color moodSad = Color(0xFFB8A9C9); // Dusty lavender
  static const Color moodAnxious = Color(0xFFD4A574); // Antique gold
  static const Color moodNeutral = Color(0xFF9A8F85); // Warm taupe

  // Surface colors for depth
  static const Color _surfaceLight = Color(0xFFFAF6F0); // Antique white
  static const Color _surfaceDark = Color(0xFF2D2A26); // Warm charcoal

  // Paper texture colors
  static const Color paperLight = Color(0xFFFAF6F0); // Antique white
  static const Color paperWarm = Color(0xFFF5EBE0); // Linen
  static const Color paperDark = Color(0xFF2D2A26); // Warm charcoal

  // Text colors
  static const Color inkLight = Color(0xFF3D3835); // Warm dark brown
  static const Color inkMuted = Color(0xFF6B635B); // Muted brown
  static const Color inkDark = Color(0xFFF5EBE0); // Linen for dark mode

  /// Light theme.
  static ThemeData light() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: _primaryLight,
      brightness: Brightness.light,
      surface: _surfaceLight,
      primary: _primaryLight,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: paperLight,
      textTheme: _buildTextTheme(Brightness.light),
      appBarTheme: _buildAppBarTheme(colorScheme, Brightness.light),
      cardTheme: _buildCardTheme(colorScheme),
      chipTheme: _buildChipTheme(colorScheme),
      floatingActionButtonTheme: _buildFabTheme(colorScheme),
      inputDecorationTheme: _buildInputTheme(colorScheme),
      dividerTheme: const DividerThemeData(
        space: 1,
        thickness: 1,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: colorScheme.surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
      ),
    );
  }

  /// Dark theme.
  static ThemeData dark() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: _primaryDark,
      brightness: Brightness.dark,
      surface: _surfaceDark,
      primary: _primaryDark,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: paperDark,
      textTheme: _buildTextTheme(Brightness.dark),
      appBarTheme: _buildAppBarTheme(colorScheme, Brightness.dark),
      cardTheme: _buildCardTheme(colorScheme),
      chipTheme: _buildChipTheme(colorScheme),
      floatingActionButtonTheme: _buildFabTheme(colorScheme),
      inputDecorationTheme: _buildInputTheme(colorScheme),
      dividerTheme: DividerThemeData(
        space: 1,
        thickness: 1,
        color: colorScheme.outlineVariant,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: colorScheme.surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
      ),
    );
  }

  /// Builds the text theme with warm, personal typography.
  /// - Playfair Display: Elegant serif for display/headlines
  /// - Lora: Comfortable serif for body/diary content
  /// - DM Sans: Humanist sans-serif for UI labels/titles
  static TextTheme _buildTextTheme(Brightness brightness) {
    final baseColor = brightness == Brightness.light ? inkLight : inkDark;
    final mutedColor = brightness == Brightness.light ? inkMuted : inkDark.withValues(alpha: 0.7);

    return TextTheme(
      // Display - Playfair Display (elegant headings)
      displayLarge: GoogleFonts.playfairDisplay(
        fontSize: 40,
        fontWeight: FontWeight.w600,
        letterSpacing: -1.0,
        color: baseColor,
      ),
      displayMedium: GoogleFonts.playfairDisplay(
        fontSize: 32,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.5,
        color: baseColor,
      ),
      displaySmall: GoogleFonts.playfairDisplay(
        fontSize: 28,
        fontWeight: FontWeight.w500,
        letterSpacing: 0,
        color: baseColor,
      ),

      // Headlines - Playfair Display
      headlineLarge: GoogleFonts.playfairDisplay(
        fontSize: 24,
        fontWeight: FontWeight.w600,
        letterSpacing: 0,
        color: baseColor,
      ),
      headlineMedium: GoogleFonts.playfairDisplay(
        fontSize: 20,
        fontWeight: FontWeight.w500,
        letterSpacing: 0,
        color: baseColor,
      ),
      headlineSmall: GoogleFonts.playfairDisplay(
        fontSize: 18,
        fontWeight: FontWeight.w500,
        letterSpacing: 0,
        color: baseColor,
      ),

      // Titles - DM Sans (UI elements)
      titleLarge: GoogleFonts.dmSans(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        letterSpacing: 0,
        color: baseColor,
      ),
      titleMedium: GoogleFonts.dmSans(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.1,
        color: baseColor,
      ),
      titleSmall: GoogleFonts.dmSans(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.1,
        color: mutedColor,
      ),

      // Body - Lora (diary content)
      bodyLarge: GoogleFonts.lora(
        fontSize: 16,
        fontWeight: FontWeight.w400,
        letterSpacing: 0.2,
        height: 1.75,
        color: baseColor,
      ),
      bodyMedium: GoogleFonts.lora(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        letterSpacing: 0.2,
        height: 1.6,
        color: baseColor,
      ),
      bodySmall: GoogleFonts.lora(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        letterSpacing: 0.3,
        color: mutedColor,
      ),

      // Labels - DM Sans (UI labels)
      labelLarge: GoogleFonts.dmSans(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.1,
        color: baseColor,
      ),
      labelMedium: GoogleFonts.dmSans(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.4,
        color: mutedColor,
      ),
      labelSmall: GoogleFonts.dmSans(
        fontSize: 10,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.4,
        color: mutedColor,
      ),
    );
  }

  static AppBarTheme _buildAppBarTheme(
      ColorScheme colorScheme, Brightness brightness) {
    return AppBarTheme(
      elevation: 0,
      scrolledUnderElevation: 1,
      backgroundColor: brightness == Brightness.light ? paperLight : paperDark,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: GoogleFonts.playfairDisplay(
        fontSize: 20,
        fontWeight: FontWeight.w600,
        color: brightness == Brightness.light ? inkLight : inkDark,
      ),
      iconTheme: IconThemeData(
        color: brightness == Brightness.light ? inkLight : inkDark,
      ),
    );
  }

  static CardThemeData _buildCardTheme(ColorScheme colorScheme) {
    return CardThemeData(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: colorScheme.outlineVariant.withValues(alpha: 0.5),
          width: 1,
        ),
      ),
      color: colorScheme.surface,
      surfaceTintColor: Colors.transparent,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
    );
  }

  static ChipThemeData _buildChipTheme(ColorScheme colorScheme) {
    return ChipThemeData(
      backgroundColor: colorScheme.surfaceContainerHighest,
      selectedColor: colorScheme.primaryContainer,
      labelStyle: GoogleFonts.dmSans(
        fontSize: 13,
        fontWeight: FontWeight.w500,
        color: colorScheme.onSurface,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      side: BorderSide.none,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    );
  }

  static FloatingActionButtonThemeData _buildFabTheme(ColorScheme colorScheme) {
    return FloatingActionButtonThemeData(
      elevation: 2,
      highlightElevation: 4,
      backgroundColor: colorScheme.primaryContainer,
      foregroundColor: colorScheme.onPrimaryContainer,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
    );
  }

  static InputDecorationTheme _buildInputTheme(ColorScheme colorScheme) {
    return InputDecorationTheme(
      filled: true,
      fillColor: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(
          color: colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(
          color: colorScheme.primary,
          width: 2,
        ),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    );
  }
}

/// Extension for mood-based colors.
extension MoodColorExtension on Mood {
  /// Gets the primary color for this mood.
  Color get color {
    // Map valence/arousal to warmer hue range
    // Valence: -1 (lavender/muted) to +1 (coral/gold)
    // Arousal: affects saturation and lightness
    final hue = ((valence + 1) / 2 * 60 + 10) % 360; // 10-70 range (warm)
    final saturation = 0.4 + (arousal.abs() * 0.3);
    final lightness = 0.5 + (arousal * 0.1);

    return HSLColor.fromAHSL(1.0, hue, saturation, lightness).toColor();
  }

  /// Gets a softer background color for this mood.
  Color get backgroundColor => color.withValues(alpha: 0.15);

  /// Gets the appropriate emoji for this mood.
  String get emoji {
    if (valence >= 0.3 && arousal >= 0.3) return '😊'; // Happy/Excited
    if (valence >= 0.3 && arousal <= -0.3) return '😌'; // Content/Calm
    if (valence <= -0.3 && arousal >= 0.3) return '😤'; // Frustrated/Anxious
    if (valence <= -0.3 && arousal <= -0.3) return '😔'; // Sad/Tired
    if (valence >= 0.3) return '🙂'; // Pleasant
    if (valence <= -0.3) return '😕'; // Unpleasant
    if (arousal >= 0.3) return '😯'; // Alert
    if (arousal <= -0.3) return '😶'; // Subdued
    return '😐'; // Neutral
  }
}
