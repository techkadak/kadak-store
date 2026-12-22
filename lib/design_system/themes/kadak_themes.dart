import 'package:flutter/material.dart';

import '../tokens/kadak_tokens.dart';

/// 9 themes — har theme pura palette hai, sirf accent badla hua nahi.
/// Kadak Pink (pink/magenta reference) default hai.
abstract final class KadakThemes {
  /// Default theme — Rohit ke pink/magenta reference hisaab se.
  static const neonDark = KadakTokens(
    id: 'neon-dark',
    name: 'Kadak Pink',
    brightness: Brightness.dark,
    background: Color(0xFF050409),
    backgroundElevated: Color(0xFF100D14),
    surface: Color(0xFF19141E),
    surfaceRaised: Color(0xFF211A28),
    accent: Color(0xFFF044B5),
    accentSecondary: Color(0xFFA83BDA),
    onAccent: Color(0xFFFFFFFF),
    textPrimary: Color(0xFFFFFFFF),
    textSecondary: Color(0xFFB9B1C0),
    textMuted: Color(0xFF817A89),
    border: Color(0xFF39263A),
    success: Color(0xFF39C98B),
    warning: Color(0xFFF0B54A),
    error: Color(0xFFED6270),
  );

  static const cyberPurple = KadakTokens(
    id: 'cyber-purple',
    name: 'Cyber Purple',
    brightness: Brightness.dark,
    background: Color(0xFF0D0A1A),
    backgroundElevated: Color(0xFF150F2B),
    surface: Color(0xFF1C1538),
    surfaceRaised: Color(0xFF261C4A),
    accent: Color(0xFF9B79E8),
    accentSecondary: Color(0xFFC084FC),
    onAccent: Color(0xFF150F2B),
    textPrimary: Color(0xFFF3EFFF),
    textSecondary: Color(0xFFB9AEDD),
    textMuted: Color(0xFF8578B5),
    border: Color(0xFF372A63),
    success: Color(0xFF39C98B),
    warning: Color(0xFFF0B54A),
    error: Color(0xFFED6270),
  );

  static const aquaBlue = KadakTokens(
    id: 'aqua-blue',
    name: 'Aqua Blue',
    brightness: Brightness.dark,
    background: Color(0xFF04121E),
    backgroundElevated: Color(0xFF082032),
    surface: Color(0xFF0C2A42),
    surfaceRaised: Color(0xFF123654),
    accent: Color(0xFF22D3EE),
    accentSecondary: Color(0xFF38BDF8),
    onAccent: Color(0xFF04121E),
    textPrimary: Color(0xFFECF8FF),
    textSecondary: Color(0xFFA5C6D9),
    textMuted: Color(0xFF6E93A8),
    border: Color(0xFF1B4666),
    success: Color(0xFF34D399),
    warning: Color(0xFFF0B54A),
    error: Color(0xFFFB7185),
  );

  static const sunsetOrange = KadakTokens(
    id: 'sunset-orange',
    name: 'Sunset Orange',
    brightness: Brightness.dark,
    background: Color(0xFF171009),
    backgroundElevated: Color(0xFF221709),
    surface: Color(0xFF2C1E0F),
    surfaceRaised: Color(0xFF3A2814),
    accent: Color(0xFFF97316),
    accentSecondary: Color(0xFFFBBF24),
    onAccent: Color(0xFF221709),
    textPrimary: Color(0xFFFFF4E8),
    textSecondary: Color(0xFFD9BFA5),
    textMuted: Color(0xFFA8896E),
    border: Color(0xFF4A341C),
    success: Color(0xFF4ADE80),
    warning: Color(0xFFFBBF24),
    error: Color(0xFFF87171),
  );

  static const crimsonRed = KadakTokens(
    id: 'crimson-red',
    name: 'Crimson Red',
    brightness: Brightness.dark,
    background: Color(0xFF140A0C),
    backgroundElevated: Color(0xFF1F1013),
    surface: Color(0xFF2A1519),
    surfaceRaised: Color(0xFF371C21),
    accent: Color(0xFFE11D48),
    accentSecondary: Color(0xFFFB7185),
    onAccent: Color(0xFFFFF1F2),
    textPrimary: Color(0xFFFFF1F2),
    textSecondary: Color(0xFFD6B3B8),
    textMuted: Color(0xFFA17D84),
    border: Color(0xFF4A262C),
    success: Color(0xFF4ADE80),
    warning: Color(0xFFFBBF24),
    error: Color(0xFFFF5268),
  );

  static const emeraldTeal = KadakTokens(
    id: 'emerald-teal',
    name: 'Emerald Teal',
    brightness: Brightness.dark,
    background: Color(0xFF04140F),
    backgroundElevated: Color(0xFF08211A),
    surface: Color(0xFF0C2B22),
    surfaceRaised: Color(0xFF12382C),
    accent: Color(0xFF10B981),
    accentSecondary: Color(0xFF2DD4BF),
    onAccent: Color(0xFF04140F),
    textPrimary: Color(0xFFECFDF5),
    textSecondary: Color(0xFFA7CFC2),
    textMuted: Color(0xFF6F9A8B),
    border: Color(0xFF1B4A3B),
    success: Color(0xFF34D399),
    warning: Color(0xFFF0B54A),
    error: Color(0xFFFB7185),
  );

  static const royalBlue = KadakTokens(
    id: 'royal-blue',
    name: 'Royal Blue',
    brightness: Brightness.dark,
    background: Color(0xFF060D24),
    backgroundElevated: Color(0xFF0B1638),
    surface: Color(0xFF101E4A),
    surfaceRaised: Color(0xFF17285E),
    accent: Color(0xFF3B82F6),
    accentSecondary: Color(0xFF60A5FA),
    onAccent: Color(0xFFEFF6FF),
    textPrimary: Color(0xFFEFF6FF),
    textSecondary: Color(0xFFAEC3E8),
    textMuted: Color(0xFF758CBD),
    border: Color(0xFF24366E),
    success: Color(0xFF34D399),
    warning: Color(0xFFF0B54A),
    error: Color(0xFFFB7185),
  );

  static const pureLight = KadakTokens(
    id: 'pure-light',
    name: 'Pure Light',
    brightness: Brightness.light,
    background: Color(0xFFF6F8FB),
    backgroundElevated: Color(0xFFFFFFFF),
    surface: Color(0xFFFFFFFF),
    surfaceRaised: Color(0xFFEDF1F7),
    accent: Color(0xFF65A30D),
    accentSecondary: Color(0xFF7C5CD6),
    onAccent: Color(0xFFFFFFFF),
    textPrimary: Color(0xFF101522),
    textSecondary: Color(0xFF47536B),
    textMuted: Color(0xFF778396),
    border: Color(0xFFD9E1EE),
    success: Color(0xFF15803D),
    warning: Color(0xFFB45309),
    error: Color(0xFFDC2626),
  );

  static const amoledBlack = KadakTokens(
    id: 'amoled-black',
    name: 'AMOLED Black',
    brightness: Brightness.dark,
    background: Color(0xFF000000),
    backgroundElevated: Color(0xFF0A0A0A),
    surface: Color(0xFF111111),
    surfaceRaised: Color(0xFF1A1A1A),
    accent: Color(0xFFA7E63D),
    accentSecondary: Color(0xFF9B79E8),
    onAccent: Color(0xFF000000),
    textPrimary: Color(0xFFFFFFFF),
    textSecondary: Color(0xFFBDBDBD),
    textMuted: Color(0xFF8A8A8A),
    border: Color(0xFF2A2A2A),
    success: Color(0xFF39C98B),
    warning: Color(0xFFF0B54A),
    error: Color(0xFFED6270),
  );

  static const all = [
    neonDark,
    cyberPurple,
    aquaBlue,
    sunsetOrange,
    crimsonRed,
    emeraldTeal,
    royalBlue,
    pureLight,
    amoledBlack,
  ];

  static KadakTokens byId(String id) =>
      all.firstWhere((t) => t.id == id, orElse: () => neonDark);
}
