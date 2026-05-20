import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:leesneel/theme/typography.dart';

ThemeData buildAppTheme() {
  const cs = ColorScheme.dark(
    primary: Color(0xFF16FF76),
    secondary: Color(0xFF16FF76),
    background: Color(0xFF080D2A),
    surface: Color(0xFF0D1016),
  );
  final manropeFamily = GoogleFonts.manrope().fontFamily;
  return ThemeData(
    brightness: Brightness.dark,
    fontFamily: manropeFamily,
    scaffoldBackgroundColor: cs.background,
    colorScheme: cs,
    textTheme: appTextTheme(cs),
    primaryTextTheme: appTextTheme(cs),
  );
}
