import 'package:flutter/material.dart';

/// Reduced-motion faisla: system setting YA user setting, dono mein se
/// ek bhi on ho toh decorative animation band.
class MotionPreferences {
  const MotionPreferences({
    required this.reduceMotion,
    required this.intensity,
  });

  final bool reduceMotion;
  final double intensity;

  static MotionPreferences of(
    BuildContext context, {
    required bool userReduceMotion,
    required double userIntensity,
  }) {
    final system = MediaQuery.disableAnimationsOf(context);
    return MotionPreferences(
      reduceMotion: system || userReduceMotion,
      intensity: userIntensity.clamp(0.0, 1.0),
    );
  }

  /// Intensity hisaab se duration — 0 par turant, 1 par pura.
  Duration scaled(Duration base) {
    if (reduceMotion) return const Duration(milliseconds: 120);
    return Duration(
      microseconds: (base.inMicroseconds * (0.4 + 0.6 * intensity)).round(),
    );
  }
}
