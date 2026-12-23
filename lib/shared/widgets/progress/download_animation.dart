import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../design_system/tokens/kadak_tokens.dart';

/// 5 downloading animation styles — 3D feel ke saath, lekin bharaav
/// hamesha asal [fraction] se hota hai. Ghoomna sirf sajawat hai,
/// percent kabhi nakli nahi. Reduced-motion par ghoomna band.
class KadakDownloadAnimation extends StatefulWidget {
  const KadakDownloadAnimation({
    super.key,
    required this.tokens,
    required this.style,
    required this.fraction,
    this.size = 64,
  });

  final KadakTokens tokens;
  final KadakDownloadStyle style;

  /// Asal progress 0..1, null = size pata nahi (indeterminate).
  final double? fraction;
  final double size;

  @override
  State<KadakDownloadAnimation> createState() => _KadakDownloadAnimationState();
}

class _KadakDownloadAnimationState extends State<KadakDownloadAnimation>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fraction = (widget.fraction ?? 0).clamp(0.0, 1.0);
    return Semantics(
      label: widget.fraction == null
          ? 'Download chal raha hai'
          : 'Download ${(fraction * 100).toStringAsFixed(0)} percent',
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) => CustomPaint(
            painter: _DownloadPainter(
              tokens: widget.tokens,
              style: widget.style,
              fraction: fraction,
              indeterminate: widget.fraction == null,
              spin: _controller.value,
            ),
          ),
        ),
      ),
    );
  }
}

class _DownloadPainter extends CustomPainter {
  const _DownloadPainter({
    required this.tokens,
    required this.style,
    required this.fraction,
    required this.indeterminate,
    required this.spin,
  });

  final KadakTokens tokens;
  final KadakDownloadStyle style;
  final double fraction;
  final bool indeterminate;
  final double spin;

  @override
  void paint(Canvas canvas, Size size) {
    switch (style) {
      case KadakDownloadStyle.cube3d:
        _cube(canvas, size);
      case KadakDownloadStyle.orbitRing:
        _orbit(canvas, size);
      case KadakDownloadStyle.liquidWave:
        _liquid(canvas, size);
      case KadakDownloadStyle.rocket:
        _rocket(canvas, size);
      case KadakDownloadStyle.blockStack:
        _blocks(canvas, size);
    }
  }

  void _cube(Canvas canvas, Size size) {
    final angle = spin * math.pi * 2;
    final cx = size.width / 2;
    final cy = size.height / 2;
    final r = size.width * 0.3;
    final squash = math.cos(angle).abs() * 0.55 + 0.45;
    final depth = math.sin(angle) * r * 0.45;
    final front = Rect.fromCenter(
      center: Offset(cx, cy),
      width: r * 2 * squash,
      height: r * 2,
    );
    final back = front.shift(Offset(depth, -r * 0.35));
    // Peeche wala hissa.
    canvas.drawRect(
      back,
      Paint()..color = tokens.accentSecondary.withValues(alpha: 0.45),
    );
    // Kinare jodne wali lakeerein — 3D gehrai.
    final edge = Paint()
      ..color = tokens.accent.withValues(alpha: 0.8)
      ..strokeWidth = 2;
    for (final corner in [
      front.topLeft,
      front.topRight,
      front.bottomLeft,
      front.bottomRight,
    ]) {
      canvas.drawLine(corner, corner + Offset(depth, -r * 0.35), edge);
    }
    // Saamne wala hissa asal progress se bharta hai.
    canvas.drawRect(
      front,
      Paint()..color = tokens.surfaceRaised.withValues(alpha: 0.85),
    );
    final fillH = front.height * fraction;
    canvas.drawRect(
      Rect.fromLTWH(front.left, front.bottom - fillH, front.width, fillH),
      Paint()..color = tokens.accent,
    );
    canvas.drawRect(
      front,
      Paint()
        ..color = tokens.accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4,
    );
    _percent(canvas, size, Offset(cx, cy));
  }

  void _orbit(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.36;
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = tokens.surfaceRaised
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7,
    );
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      math.pi * 2 * (indeterminate ? 0.3 : fraction),
      false,
      Paint()
        ..color = tokens.accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7
        ..strokeCap = StrokeCap.round,
    );
    // Ghoomta grah — 3D orbit feel.
    final a = spin * math.pi * 2;
    final planet =
        center + Offset(math.cos(a) * radius, math.sin(a) * radius * 0.42);
    canvas.drawCircle(planet, 7, Paint()..color = tokens.accentSecondary);
    canvas.drawCircle(
      planet + const Offset(-2, -2),
      2.6,
      Paint()..color = Colors.white.withValues(alpha: 0.85),
    );
    _percent(canvas, size, center);
  }

  void _liquid(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.38;
    canvas.save();
    canvas.clipPath(
      Path()..addOval(Rect.fromCircle(center: center, radius: radius)),
    );
    canvas.drawCircle(center, radius, Paint()..color = tokens.surfaceRaised);
    final level = center.dy + radius - radius * 2 * fraction;
    final wave = Path()..moveTo(center.dx - radius, size.height);
    for (var x = -radius; x <= radius; x += 4) {
      wave.lineTo(
        center.dx + x,
        level + math.sin(x / 9 + spin * math.pi * 2) * 3.5,
      );
    }
    wave
      ..lineTo(center.dx + radius, size.height)
      ..close();
    canvas.drawPath(wave, Paint()..color = tokens.accent);
    canvas.restore();
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = tokens.accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6,
    );
    // Sheeshe ki chamak.
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius * 0.78),
      math.pi * 0.9,
      math.pi * 0.5,
      false,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );
    _percent(canvas, size, center);
  }

  void _rocket(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final bob = math.sin(spin * math.pi * 2) * 3;
    final rise = fraction * size.height * 0.34;
    final cy = size.height * 0.66 - rise + bob;
    // Raasta.
    canvas.drawLine(
      Offset(cx, size.height * 0.92),
      Offset(cx, size.height * 0.14),
      Paint()
        ..color = tokens.surfaceRaised
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawLine(
      Offset(cx, size.height * 0.92),
      Offset(cx, size.height * 0.92 - fraction * size.height * 0.78),
      Paint()
        ..color = tokens.accent
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round,
    );
    // Rocket body.
    final body = Path()
      ..moveTo(cx, cy - 20)
      ..quadraticBezierTo(cx + 11, cy - 6, cx + 9, cy + 10)
      ..lineTo(cx - 9, cy + 10)
      ..quadraticBezierTo(cx - 11, cy - 6, cx, cy - 20);
    canvas.drawPath(body, Paint()..color = tokens.accent);
    canvas.drawCircle(
      Offset(cx, cy - 4),
      4.4,
      Paint()..color = tokens.onAccent,
    );
    // Pankh.
    for (final side in [-1.0, 1.0]) {
      final fin = Path()
        ..moveTo(cx + side * 8, cy + 2)
        ..lineTo(cx + side * 16, cy + 14)
        ..lineTo(cx + side * 8, cy + 12)
        ..close();
      canvas.drawPath(fin, Paint()..color = tokens.accentSecondary);
    }
    // Aag — lambai spin se hilti hai.
    final flame = 10 + math.sin(spin * math.pi * 4).abs() * 7;
    final fire = Path()
      ..moveTo(cx - 5, cy + 11)
      ..lineTo(cx, cy + 11 + flame)
      ..lineTo(cx + 5, cy + 11)
      ..close();
    canvas.drawPath(fire, Paint()..color = tokens.warning);
    _percent(canvas, size, Offset(cx, size.height * 0.08));
  }

  void _blocks(Canvas canvas, Size size) {
    const cols = 4;
    const rows = 4;
    final cell = size.width / (cols + 1);
    final total = cols * rows;
    final filled = (fraction * total).round();
    for (var i = 0; i < total; i++) {
      final col = i % cols;
      final row = rows - 1 - (i ~/ cols);
      final rect = Rect.fromLTWH(
        cell * 0.5 + col * cell + 1.5,
        cell * 0.5 + row * cell + 1.5,
        cell - 3,
        cell - 3,
      );
      final isFilled = i < filled;
      // Upar wali satah — isometric 3D feel.
      if (isFilled) {
        final top = Path()
          ..moveTo(rect.left, rect.top)
          ..lineTo(rect.left + 4, rect.top - 4)
          ..lineTo(rect.right + 4, rect.top - 4)
          ..lineTo(rect.right, rect.top)
          ..close();
        canvas.drawPath(
          top,
          Paint()..color = tokens.accentSecondary.withValues(alpha: 0.85),
        );
      }
      canvas.drawRect(
        rect,
        Paint()..color = isFilled ? tokens.accent : tokens.surfaceRaised,
      );
    }
  }

  void _percent(Canvas canvas, Size size, Offset center) {
    if (indeterminate) return;
    final painter = TextPainter(
      text: TextSpan(
        text: '${(fraction * 100).toStringAsFixed(0)}%',
        style: TextStyle(
          color: tokens.textPrimary,
          fontSize: size.width * 0.2,
          fontWeight: FontWeight.w900,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(
      canvas,
      center - Offset(painter.width / 2, painter.height / 2),
    );
  }

  @override
  bool shouldRepaint(_DownloadPainter old) =>
      old.fraction != fraction ||
      old.spin != spin ||
      old.style != style ||
      old.tokens.id != tokens.id;
}
