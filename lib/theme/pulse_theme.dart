import 'package:flutter/material.dart';

import '../models/song.dart';

class PulseSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
}

class PulseColors {
  // Aura Stitch Dark Palette
  static const Color darkBg = Color(0xFF131317);
  static const Color darkSurfaceLowest = Color(0xFF0E0E12);
  static const Color darkSurfaceLow = Color(0xFF1B1B1F);
  static const Color darkSurface = Color(0xFF1F1F23);
  static const Color darkCard = Color(0xFF2A292E);
  static const Color darkCardHighest = Color(0xFF353439);
  static const Color darkBorder = Color(0xFF534434);
  static const Color darkTextPrimary = Color(0xFFE4E1E7);
  static const Color darkTextSecondary = Color(0xFFD8C3AD);
  static const Color darkAccent = Color(0xFFFFC174);
  static const Color darkPrimaryContainer = Color(0xFFF59E0B);
  static const Color darkOnPrimaryContainer = Color(0xFF2A1700);
  static const Color darkSecondary = Color(0xFFD0BCFF);
  static const Color darkSecondaryContainer = Color(0xFF571BC1);
  static const Color darkTertiary = Color(0xFFFFB9D2);

  // Aura Light Palette (High-contrast companion)
  static const Color lightBg = Color(0xFFF8F6F2);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightCard = Color(0xFFEFECE6);
  static const Color lightBorder = Color(0xFFD6CEC2);
  static const Color lightTextPrimary = Color(0xFF131317);
  static const Color lightTextSecondary = Color(0xFF5A5248);
  static const Color lightAccent = Color(0xFFD97706);
  static const Color lightSecondaryAccent = Color(0xFF6D28D9);

  /// Curated jewel-tone tints for smooth Now Playing background transitions.
  static const List<Color> _songAurasDark = [
    Color(0xFF3B2410), // Warm Amber
    Color(0xFF2B184B), // Deep Violet
    Color(0xFF3E182D), // Velvet Rose
    Color(0xFF162742), // Midnight Indigo
    Color(0xFF133336), // Deep Teal
    Color(0xFF2A2212), // Burnished Gold
  ];

  static const List<Color> _songAurasLight = [
    Color(0xFFFFE4C4),
    Color(0xFFE9DDFF),
    Color(0xFFFFD9E4),
    Color(0xFFDCE6FF),
    Color(0xFFCDEEEB),
    Color(0xFFFDE6C4),
  ];

  static Color auraForSong(Song? song, Brightness brightness) {
    if (song == null) {
      return brightness == Brightness.dark ? darkSurface : lightCard;
    }
    final palette =
        brightness == Brightness.dark ? _songAurasDark : _songAurasLight;
    final hash = (song.id ^ song.artist.hashCode).abs();
    return palette[hash % palette.length];
  }
}

class PulseTheme {
  static ThemeData dark() => _buildTheme(Brightness.dark);
  static ThemeData light() => _buildTheme(Brightness.light);

  static ThemeData _buildTheme(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final bg = isDark ? PulseColors.darkBg : PulseColors.lightBg;
    final surface = isDark ? PulseColors.darkSurface : PulseColors.lightSurface;
    final card = isDark ? PulseColors.darkCard : PulseColors.lightCard;
    final border = isDark ? PulseColors.darkBorder : PulseColors.lightBorder;
    final textPrimary =
        isDark ? PulseColors.darkTextPrimary : PulseColors.lightTextPrimary;
    final textSecondary =
        isDark ? PulseColors.darkTextSecondary : PulseColors.lightTextSecondary;
    final accent = isDark ? PulseColors.darkAccent : PulseColors.lightAccent;
    final primaryContainer =
        isDark ? PulseColors.darkPrimaryContainer : PulseColors.lightAccent;
    final secondary =
        isDark ? PulseColors.darkSecondary : PulseColors.lightSecondaryAccent;

    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: accent,
      onPrimary: isDark ? PulseColors.darkOnPrimaryContainer : Colors.white,
      primaryContainer: primaryContainer,
      onPrimaryContainer:
          isDark ? PulseColors.darkOnPrimaryContainer : Colors.white,
      secondary: secondary,
      onSecondary: isDark ? const Color(0xFF23005C) : Colors.white,
      secondaryContainer: isDark
          ? PulseColors.darkSecondaryContainer
          : const Color(0xFFEDE9FE),
      error: isDark ? const Color(0xFFFFB4AB) : const Color(0xFFBA1A1A),
      onError: isDark ? const Color(0xFF690005) : Colors.white,
      surface: surface,
      onSurface: textPrimary,
      surfaceContainerHighest: card,
      onSurfaceVariant: textSecondary,
      outline: border,
    );

    // 4-level type scale matching Aura Stitch design
    final textTheme = TextTheme(
      headlineMedium: TextStyle(
        fontSize: 24,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.4,
        height: 1.25,
        color: textPrimary,
      ),
      titleLarge: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.2,
        height: 1.3,
        color: textPrimary,
      ),
      titleMedium: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        height: 1.3,
        color: textPrimary,
      ),
      bodyMedium: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        height: 1.4,
        color: textPrimary,
      ),
      bodySmall: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        height: 1.35,
        color: textSecondary,
      ),
      labelSmall: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.5,
        color: textSecondary,
      ),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: bg,
      cardColor: card,
      dividerColor: border,
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: bg,
        foregroundColor: textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: isDark ? PulseColors.darkSurfaceLowest : surface,
        indicatorColor: primaryContainer.withValues(alpha: 0.18),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return IconThemeData(color: accent);
          }
          return IconThemeData(color: textSecondary);
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: accent,
            );
          }
          return TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: textSecondary,
          );
        }),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: card,
        contentTextStyle: TextStyle(color: textPrimary),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}
