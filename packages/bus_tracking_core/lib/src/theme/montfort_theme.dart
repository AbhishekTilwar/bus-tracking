import 'package:flutter/material.dart';

class MontfortColors {
  static const Color royalBlue = Color(0xFF0F4C45);
  static const Color deepRoyal = Color(0xFF0B332F);
  static const Color skyBlue = Color(0xFF5FB3A5);
  static const Color softBlueBg = Color(0xFFFAF9F6);
  static const Color cardWhite = Color(0xFFFFFFFF);
  static const Color borderBlue = Color(0xFFE2E7E3);
  static const Color goldAccent = Color(0xFFE99A32);

  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF475569);

  static const Color successGreen = Color(0xFF16A34A);
  static const Color warningAmber = Color(0xFFD97706);
  static const Color dangerRed = Color(0xFFDC2626);
}

class MontfortTheme {
  static ThemeData light() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: MontfortColors.royalBlue,
      primary: MontfortColors.royalBlue,
      secondary: MontfortColors.skyBlue,
      surface: MontfortColors.cardWhite,
      error: MontfortColors.dangerRed,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: MontfortColors.softBlueBg,
      appBarTheme: const AppBarTheme(
        backgroundColor: MontfortColors.cardWhite,
        foregroundColor: MontfortColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 1,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: MontfortColors.textPrimary,
          fontSize: 19,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
        ),
      ),
      cardTheme: CardThemeData(
        color: MontfortColors.cardWhite,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: MontfortColors.borderBlue, width: 1),
        ),
        margin: EdgeInsets.zero,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: MontfortColors.royalBlue,
          foregroundColor: Colors.white,
          minimumSize: const Size(double.infinity, 56),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: MontfortColors.royalBlue,
          minimumSize: const Size(double.infinity, 52),
          side: const BorderSide(color: MontfortColors.royalBlue, width: 1.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: MontfortColors.borderBlue),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: MontfortColors.borderBlue),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: MontfortColors.royalBlue,
            width: 2,
          ),
        ),
      ),
      textTheme: const TextTheme(
        headlineMedium: TextStyle(
          fontSize: 26,
          fontWeight: FontWeight.w800,
          color: MontfortColors.textPrimary,
          letterSpacing: -0.4,
        ),
        titleLarge: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: MontfortColors.textPrimary,
        ),
        titleMedium: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: MontfortColors.textPrimary,
        ),
        bodyLarge: TextStyle(fontSize: 16, color: MontfortColors.textPrimary),
        bodyMedium: TextStyle(
          fontSize: 14,
          color: MontfortColors.textSecondary,
        ),
      ),
    );
  }
}
