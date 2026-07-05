import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // Color Palette
  static const Color darkBg = Color(0xFF0C0C0E);
  static const Color obsidianBg = Color(0xFF121214);
  static const Color cardDark = Color(0xFF1E1E24);
  static const Color borderLight = Color(0x1AFFFFFF);
  
  // Accents
  static const Color accentViolet = Color(0xFF9D4EDD);
  static const Color accentAzure = Color(0xFF00B4D8);
  static const Color successGreen = Color(0xFF70E000);
  static const Color errorRed = Color(0xFFFF4D6D);
  static const Color textMain = Color(0xFFE2E2E9);
  static const Color textMuted = Color(0xFF94A3B8);

  // Gradient Constants
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [accentViolet, accentAzure],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient correctGradient = LinearGradient(
    colors: [Color(0xFF38B000), Color(0xFF70E000)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient errorGradient = LinearGradient(
    colors: [Color(0xFFC9184A), Color(0xFFFF4D6D)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // Glassmorphic Card decoration
  static BoxDecoration glassCardDecoration({
    Color color = cardDark,
    double borderRadius = 16.0,
    Border? border,
  }) {
    return BoxDecoration(
      color: color.withOpacity(0.85),
      borderRadius: BorderRadius.circular(borderRadius),
      border: border ?? Border.all(color: borderLight, width: 1.0),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withOpacity(0.25),
          blurRadius: 10,
          offset: const Offset(0, 4),
        ),
      ],
    );
  }

  // Get Dark ThemeData
  static ThemeData get darkTheme {
    return ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: darkBg,
      primaryColor: accentViolet,
      cardColor: cardDark,
      colorScheme: const ColorScheme.dark(
        primary: accentViolet,
        secondary: accentAzure,
        surface: cardDark,
        error: errorRed,
      ),
      textTheme: GoogleFonts.interTextTheme(
        ThemeData.dark().textTheme,
      ).copyWith(
        displayLarge: GoogleFonts.outfit(
          fontSize: 32,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
        displayMedium: GoogleFonts.outfit(
          fontSize: 24,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
        titleLarge: GoogleFonts.outfit(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
        bodyLarge: GoogleFonts.inter(
          fontSize: 16,
          color: textMain,
        ),
        bodyMedium: GoogleFonts.inter(
          fontSize: 14,
          color: textMuted,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: cardDark.withOpacity(0.5),
        hintStyle: GoogleFonts.inter(color: textMuted, fontSize: 14),
        labelStyle: GoogleFonts.inter(color: textMain, fontSize: 14),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: borderLight),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: accentAzure),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: errorRed),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: errorRed, width: 2),
        ),
      ),
      buttonTheme: const ButtonThemeData(
        buttonColor: accentViolet,
        textTheme: ButtonTextTheme.primary,
      ),
    );
  }
}
