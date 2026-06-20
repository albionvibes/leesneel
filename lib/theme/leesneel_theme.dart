import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Компактная типографическая шкала Leesneel (только Manrope).
/// Между Material 2 defaults и агрессивной кастомной шкалой.
TextTheme leesneelTextTheme(ColorScheme cs) {
  final manrope = GoogleFonts.manrope;
  final onSurface = cs.onSurface;

  return TextTheme(
    headlineLarge: manrope(
      fontSize: 26,
      fontWeight: FontWeight.w700,
      height: 1.15,
      color: onSurface,
    ),
    headlineMedium: manrope(
      fontSize: 22,
      fontWeight: FontWeight.w600,
      height: 1.2,
      color: onSurface,
    ),
    headlineSmall: manrope(
      fontSize: 18,
      fontWeight: FontWeight.w600,
      height: 1.25,
      color: onSurface,
    ),
    titleLarge: manrope(
      fontSize: 20,
      fontWeight: FontWeight.w600,
      height: 1.3,
      color: onSurface,
    ),
    titleMedium: manrope(
      fontSize: 17,
      fontWeight: FontWeight.w600,
      height: 1.3,
      color: onSurface,
    ),
    titleSmall: manrope(
      fontSize: 15,
      fontWeight: FontWeight.w500,
      height: 1.35,
      color: onSurface,
    ),
    bodyLarge: manrope(
      fontSize: 16,
      fontWeight: FontWeight.w400,
      height: 1.45,
      color: onSurface,
    ),
    bodyMedium: manrope(
      fontSize: 15,
      fontWeight: FontWeight.w400,
      height: 1.45,
      color: onSurface,
    ),
    bodySmall: manrope(
      fontSize: 13,
      fontWeight: FontWeight.w400,
      height: 1.35,
      color: onSurface.withOpacity(0.72),
    ),
    labelLarge: manrope(
      fontSize: 14,
      fontWeight: FontWeight.w600,
      letterSpacing: 0.15,
      color: cs.onPrimary,
    ),
    labelMedium: manrope(
      fontSize: 12,
      fontWeight: FontWeight.w600,
      color: onSurface,
    ),
    labelSmall: manrope(
      fontSize: 11,
      fontWeight: FontWeight.w500,
      color: onSurface.withOpacity(0.72),
    ),
  );
}

/// Общие текстовые паттерны, которые не должны наследовать жирность темы.
abstract final class LeesneelTheme {
  LeesneelTheme._();

  static const Color background = Color(0xFF080D2A);
  static const Color surface = Color(0xFF0D1016);
  static const Color surfaceVariant = Color(0xFF151A2A);
  static const Color primary = Color(0xFF16FF76);

  /// Эмодзи в маленьких плитках карточек (44×44).
  static const TextStyle cardEmoji = TextStyle(fontSize: 22, height: 1);

  static ThemeData build() {
    const cs = ColorScheme.dark(
      primary: primary,
      onPrimary: Colors.black,
      secondary: primary,
      background: background,
      surface: surface,
      onBackground: Colors.white,
      onSurface: Colors.white,
      surfaceVariant: surfaceVariant,
      outline: Color(0xFF6B7280),
    );

    final textTheme = leesneelTextTheme(cs);
    final manropeFamily = GoogleFonts.manrope().fontFamily;

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      fontFamily: manropeFamily,
      scaffoldBackgroundColor: background,
      canvasColor: surface,
      colorScheme: cs,
      textTheme: textTheme,
      primaryTextTheme: textTheme,
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        titleTextStyle: textTheme.titleLarge,
        contentTextStyle: textTheme.bodyMedium,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.white.withOpacity(0.18)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: primary.withOpacity(0.9), width: 1.5),
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.white.withOpacity(0.18)),
        ),
        hintStyle: textTheme.bodySmall,
        labelStyle: textTheme.bodySmall,
        errorStyle: textTheme.bodySmall?.copyWith(
          color: const Color(0xFFEF4444),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: textTheme.labelLarge,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: textTheme.labelLarge,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          textStyle: textTheme.labelLarge,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        contentTextStyle: textTheme.bodyMedium,
      ),
    );
  }
}
