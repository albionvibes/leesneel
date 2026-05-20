import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

final _manrope = GoogleFonts.manrope;
final _inter = GoogleFonts.inter;

TextTheme appTextTheme(ColorScheme cs) => TextTheme(
      displayLarge: _manrope(
        fontSize: 32,
        fontWeight: FontWeight.w600,
        height: 1.2,
        color: cs.onBackground,
      ),
      headlineLarge: _manrope(
        fontSize: 24,
        fontWeight: FontWeight.w600,
        height: 1.2,
        color: cs.onBackground,
      ),
      titleLarge: _manrope(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        height: 1.3,
        color: cs.onBackground,
      ),
      bodyLarge: _inter(
        fontSize: 16,
        fontWeight: FontWeight.w400,
        height: 1.4,
        color: cs.onBackground,
      ),
      bodyMedium: _inter(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        height: 1.4,
        color: cs.onBackground,
      ),
      labelLarge: _inter(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.5,
        color: cs.onPrimary,
      ),
      caption: _inter(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        height: 1.2,
        color: cs.onBackground.withOpacity(0.75),
      ),
    );
