import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

final _manrope = GoogleFonts.manrope;
final _inter = GoogleFonts.inter;

TextTheme appTextTheme(ColorScheme cs) => TextTheme(
      displayLarge: _manrope(
        fontSize: 40,
        fontWeight: FontWeight.w700,
        height: 1.1,
        color: cs.onBackground,
      ),
      headlineLarge: _manrope(
        fontSize: 32,
        fontWeight: FontWeight.w700,
        height: 1.15,
        color: cs.onBackground,
      ),
      headlineMedium: _manrope(
        fontSize: 24,
        fontWeight: FontWeight.w700,
        height: 1.2,
        color: cs.onBackground,
      ),
      headlineSmall: _manrope(
        fontSize: 20,
        fontWeight: FontWeight.w600,
        height: 1.25,
        color: cs.onBackground,
      ),
      titleLarge: _manrope(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        height: 1.3,
        color: cs.onBackground,
      ),
      titleMedium: _manrope(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        height: 1.3,
        color: cs.onBackground,
      ),
      titleSmall: _manrope(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        height: 1.3,
        color: cs.onBackground,
      ),
      bodyLarge: _inter(
        fontSize: 18,
        fontWeight: FontWeight.w400,
        height: 1.45,
        color: cs.onBackground,
      ),
      bodyMedium: _inter(
        fontSize: 16,
        fontWeight: FontWeight.w400,
        height: 1.45,
        color: cs.onBackground,
      ),
      bodySmall: _inter(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        height: 1.35,
        color: cs.onBackground.withOpacity(0.75),
      ),
      labelLarge: _inter(
        fontSize: 15,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.5,
        color: cs.onPrimary,
      ),
      labelMedium: _inter(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: cs.onBackground,
      ),
      labelSmall: _inter(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: cs.onBackground.withOpacity(0.82),
      ),
    );
