import 'package:flutter/material.dart';

import '../tokens/kadak_tokens.dart';

/// 7 font families. Font files binary upload honge; tab tak family naam
/// milne par bhi Flutter system font par fallback karta hai.
abstract final class KadakFonts {
  static const all = [
    'Sora',
    'Inter',
    'Plus Jakarta Sans',
    'Space Grotesk',
    'Poppins',
    'Orbitron',
    'Rajdhani',
  ];
  static const headingDefault = 'Sora';
  static const bodyDefault = 'Inter';
}

/// Theme ki typography identity: heading font/weight/spacing theme se,
/// body user ki font choice se — pixel/pencil jaise themes mein body
/// bhi theme font leta hai taaki poori pehchan badle.
TextTheme kadakTextTheme(KadakTokens t, String fontFamily) {
  final heading = t.headingFontFamily ?? fontFamily;
  final body = t.bodyFontFamily ?? fontFamily;
  TextStyle head(double size, Color color, {double height = 1.2}) => TextStyle(
    fontFamily: heading,
    fontSize: size,
    fontWeight: t.headingWeight,
    color: color,
    height: height,
    letterSpacing: t.headingLetterSpacing,
  );
  TextStyle style(
    double size,
    FontWeight weight,
    Color color, {
    double height = 1.25,
  }) => TextStyle(
    fontFamily: body,
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: height,
  );
  return TextTheme(
    displaySmall: head(32, t.textPrimary, height: 1.15),
    headlineSmall: head(24, t.textPrimary),
    titleLarge: head(19, t.textPrimary),
    titleMedium: style(16, FontWeight.w600, t.textPrimary),
    bodyLarge: style(15, FontWeight.w400, t.textPrimary, height: 1.45),
    bodyMedium: style(14, FontWeight.w400, t.textSecondary, height: 1.45),
    bodySmall: style(12, FontWeight.w400, t.textSecondary),
    labelSmall: style(11, FontWeight.w600, t.textMuted),
  );
}
