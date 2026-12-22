import 'package:flutter/material.dart';

/// Ek theme ke saare rang — widgets sirf yahi tokens use karte hain,
/// apne hardcoded rang nahi.
class KadakTokens {
  const KadakTokens({
    required this.id,
    required this.name,
    required this.brightness,
    required this.background,
    required this.backgroundElevated,
    required this.surface,
    required this.surfaceRaised,
    required this.accent,
    required this.accentSecondary,
    required this.onAccent,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.border,
    required this.success,
    required this.warning,
    required this.error,
  });

  final String id;
  final String name;
  final Brightness brightness;
  final Color background;
  final Color backgroundElevated;
  final Color surface;
  final Color surfaceRaised;
  final Color accent;
  final Color accentSecondary;
  final Color onAccent;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color border;
  final Color success;
  final Color warning;
  final Color error;
}

/// Spacing / radius / size — 4-point system, har screen par ek jaisa.
abstract final class KadakSpacing {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 20.0;
  static const xxl = 24.0;
  static const screenInset = 20.0;
  static const cardRadius = 20.0;
  static const compactRadius = 14.0;
  static const buttonHeight = 52.0;
  static const searchHeight = 54.0;
  static const minTouchTarget = 48.0;
}
