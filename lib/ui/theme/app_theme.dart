import 'package:flutter/material.dart';

import '../../domain/entry.dart' show Mood;

/// Memory Atlas Diary theme.
///
/// Designed for calm, beautiful aesthetics with mood-aware colors.
class AppTheme {
  AppTheme._();

  // Brand colors - soft, calming palette
  static const Color _primaryLight = Color(0xFF5C6BC0); // Indigo 400
  static const Color _primaryDark = Color(0xFF7986CB); // Indigo 300

  // Semantic mood colors
  static const Color moodHappy = Color(0xFF66BB6A); // Green 400
  static const Color moodCalm = Color(0xFF42A5F5); // Blue 400
  static const Color moodSad = Color(0xFF7E57C2); // Purple 400
  static const Color moodAnxious = Color(0xFFEF5350); // Red 400
  static const Color moodNeutral = Color(0xFF78909C); // Blue Grey 400

  // Surface colors for depth
  static const Color _surfaceLight = Color(0xFFFAFAFA);
  static const Color _surfaceDark = Color(0xFF121212);

  // Paper texture colors
  static const Color paperLight = Color(0xFFF8F6F1);
  static const Color paperDark = Color(0xFF1E1E1E);

  /// Light theme.
  static ThemeData light() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: _primaryLight,
      brightness: Brightness.light,
      surface: _surfaceLight,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: paperLight,
      fontFamily: 'System',
      textTheme: _buildTextTheme(colorScheme),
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
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: paperDark,
      fontFamily: 'System',
      textTheme: _buildTextTheme(colorScheme),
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

  static TextTheme _buildTextTheme(ColorScheme colorScheme) {
    return TextTheme(
      // Display - for large hero text
      displayLarge: TextStyle(
        fontSize: 40,
        fontWeight: FontWeight.w300,
        letterSpacing: -1.0,
        color: colorScheme.onSurface,
      ),
      displayMedium: TextStyle(
        fontSize: 32,
        fontWeight: FontWeight.w300,
        letterSpacing: -0.5,
        color: colorScheme.onSurface,
      ),
      displaySmall: TextStyle(
        fontSize: 28,
        fontWeight: FontWeight.w400,
        letterSpacing: 0,
        color: colorScheme.onSurface,
      ),

      // Headline - for section headers
      headlineLarge: TextStyle(
        fontSize: 24,
        fontWeight: FontWeight.w500,
        letterSpacing: 0,
        color: colorScheme.onSurface,
      ),
      headlineMedium: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w500,
        letterSpacing: 0,
        color: colorScheme.onSurface,
      ),
      headlineSmall: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w500,
        letterSpacing: 0,
        color: colorScheme.onSurface,
      ),

      // Title - for cards and list items
      titleLarge: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        letterSpacing: 0,
        color: colorScheme.onSurface,
      ),
      titleMedium: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.1,
        color: colorScheme.onSurface,
      ),
      titleSmall: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.1,
        color: colorScheme.onSurfaceVariant,
      ),

      // Body - for content
      bodyLarge: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w400,
        letterSpacing: 0.2,
        height: 1.5,
        color: colorScheme.onSurface,
      ),
      bodyMedium: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        letterSpacing: 0.2,
        height: 1.4,
        color: colorScheme.onSurface,
      ),
      bodySmall: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        letterSpacing: 0.3,
        color: colorScheme.onSurfaceVariant,
      ),

      // Label - for buttons and captions
      labelLarge: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.1,
        color: colorScheme.onSurface,
      ),
      labelMedium: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.4,
        color: colorScheme.onSurfaceVariant,
      ),
      labelSmall: TextStyle(
        fontSize: 10,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.4,
        color: colorScheme.onSurfaceVariant,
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
      titleTextStyle: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w600,
        color: colorScheme.onSurface,
      ),
      iconTheme: IconThemeData(
        color: colorScheme.onSurface,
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
      labelStyle: TextStyle(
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
    // Map valence/arousal to hue
    // Valence: -1 (red/purple) to +1 (green/blue)
    // Arousal: affects saturation and lightness
    final hue = ((valence + 1) / 2 * 120 + 180) % 360; // 180-300 range
    final saturation = 0.5 + (arousal.abs() * 0.3);
    final lightness = 0.45 + (arousal * 0.1);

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
