import 'package:flutter/material.dart';

/// Ek animation track — absolute start/end offset, half-open [start, end).
class TimelineTrack {
  const TimelineTrack({
    required this.id,
    required this.start,
    required this.end,
    this.curve = Curves.easeOutCubic,
    this.decorative = false,
  });

  final String id;
  final Duration start;
  final Duration end;
  final Curve curve;

  /// Decorative track reduced-motion mein band ho jata hai.
  final bool decorative;

  void validate(Duration timelineDuration) {
    if (start.isNegative) {
      throw ArgumentError('Track $id: start negative nahi ho sakta');
    }
    if (end <= start) {
      throw ArgumentError('Track $id: end start se bada hona chahiye');
    }
    if (end > timelineDuration) {
      throw ArgumentError('Track $id: end timeline duration se bahar hai');
    }
  }

  /// Half-open boundary: start par exactly 0, end par exactly 1.
  double progressAt(Duration position) {
    if (position <= start) return 0.0;
    if (position >= end) return 1.0;
    final elapsed = position.inMicroseconds - start.inMicroseconds;
    final total = end.inMicroseconds - start.inMicroseconds;
    return curve.transform((elapsed / total).clamp(0.0, 1.0));
  }

  bool isActiveAt(Duration position) => position >= start && position < end;
}

/// Standalone progress calculation (spec API).
double progressAt({
  required Duration position,
  required Duration start,
  required Duration end,
  required Curve curve,
}) {
  if (position <= start) return 0.0;
  if (position >= end) return 1.0;
  final elapsed = position.inMicroseconds - start.inMicroseconds;
  final total = end.inMicroseconds - start.inMicroseconds;
  return curve.transform((elapsed / total).clamp(0.0, 1.0));
}
