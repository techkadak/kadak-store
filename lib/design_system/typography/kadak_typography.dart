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

TextTheme kadakTextTheme(KadakTokens t, String fontFamily) {
  TextStyle style(double size, FontWeight weight, Color color,
          {double height = 1.25}) =>
      TextStyle(
        fontFamily: fontFamily,
        fontSize: size,
        fontWeight: weight,
        color: color,
        height: height,
      );
  return TextTheme(
    displaySmall: style(32, FontWeight.w800, t.textPrimary, height: 1.15),
    headlineSmall: style(24, FontWeight.w700, t.textPrimary, height: 1.2),
    titleLarge: style(19, FontWeight.w700, t.textPrimary),
    titleMedium: style(16, FontWeight.w600, t.textPrimary),
    bodyLarge: style(15, FontWeight.w400, t.textPrimary, height: 1.45),
    bodyMedium: style(14, FontWeight.w400, t.textSecondary, height: 1.45),
    bodySmall: style(12, FontWeight.w400, t.textSecondary),
    labelSmall: style(11, FontWeight.w600, t.textMuted),
  );
}
