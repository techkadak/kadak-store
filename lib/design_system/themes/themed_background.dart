import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../tokens/kadak_tokens.dart';

/// Har theme ka background effect — ek static CustomPainter, koi
/// animation ya blur nahi, isliye low-end phone par bhi halka hai.
/// Scaffold transparent rehta hai, ye peeche paint hota hai.
class ThemedBackground extends StatelessWidget {
  const ThemedBackground({super.key, required this.tokens, this.child});

  final KadakTokens tokens;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        ColoredBox(color: tokens.background),
        RepaintBoundary(child: CustomPaint(painter: _EffectPainter(tokens))),
        ?child,
      ],
    );
  }
}

class _EffectPainter extends CustomPainter {
  const _EffectPainter(this.t);
  final KadakTokens t;

  @override
  void paint(Canvas canvas, Size size) {
    switch (t.backgroundEffect) {
      case KadakBackgroundEffect.none:
      case KadakBackgroundEffect.minimal:
        break;
      case KadakBackgroundEffect.crtScanlines:
        _glowBlobs(canvas, size, [t.accent, t.accentSecondary]);
        final paint = Paint()..color = Colors.black.withValues(alpha: 0.22);
        for (var y = 0.0; y < size.height; y += 4) {
          canvas.drawRect(Rect.fromLTWH(0, y, size.width, 1.4), paint);
        }
      case KadakBackgroundEffect.glassGlow:
      case KadakBackgroundEffect.dynamicBlobs:
        _glowBlobs(canvas, size, [t.accent, t.accentSecondary, t.accent]);
      case KadakBackgroundEffect.liquidAurora:
        _aurora(canvas, size);
      case KadakBackgroundEffect.cinematic:
        _cinematic(canvas, size);
      case KadakBackgroundEffect.pixelGrid:
        _grid(canvas, size, 16, t.border.withValues(alpha: 0.35), 1);
        _pixelBlocks(canvas, size);
      case KadakBackgroundEffect.paper:
        _paper(canvas, size);
      case KadakBackgroundEffect.rainbow:
        _rainbow(canvas, size);
      case KadakBackgroundEffect.hudGrid:
        _grid(canvas, size, 36, t.accent.withValues(alpha: 0.10), 1);
        _glowBlobs(canvas, size, [t.accent, t.accentSecondary]);
      case KadakBackgroundEffect.dotted:
        _dots(canvas, size);
      case KadakBackgroundEffect.sparkle:
        _glowBlobs(canvas, size, [t.accent, t.accentSecondary]);
        _sparkles(canvas, size);
      case KadakBackgroundEffect.doodle:
        _doodles(canvas, size);
      case KadakBackgroundEffect.folderTabs:
        _folderShapes(canvas, size);
      case KadakBackgroundEffect.avatarBubbles:
        _avatarBubbles(canvas, size);
      case KadakBackgroundEffect.sunnyRays:
        _sunnyRays(canvas, size);
      case KadakBackgroundEffect.neonHalo:
        _neonHalo(canvas, size);
      case KadakBackgroundEffect.auroraGlass:
        _auroraGlass(canvas, size);
      case KadakBackgroundEffect.zenithCalm:
        _zenithCalm(canvas, size);
      case KadakBackgroundEffect.brutalShapes:
        _brutalShapes(canvas, size);
    }
  }

  void _glowBlobs(Canvas canvas, Size size, List<Color> colors) {
    final spots = [
      Offset(size.width * 0.12, size.height * 0.08),
      Offset(size.width * 0.92, size.height * 0.3),
      Offset(size.width * 0.3, size.height * 0.92),
    ];
    for (var i = 0; i < spots.length; i++) {
      final color = colors[i % colors.length];
      final radius = size.width * (0.55 - i * 0.08);
      final paint = Paint()
        ..shader = RadialGradient(
          colors: [color.withValues(alpha: 0.20), color.withValues(alpha: 0)],
        ).createShader(Rect.fromCircle(center: spots[i], radius: radius));
      canvas.drawCircle(spots[i], radius, paint);
    }
  }

  void _aurora(Canvas canvas, Size size) {
    for (var band = 0; band < 3; band++) {
      final color = t.accentGradient[band % t.accentGradient.length];
      final path = Path()..moveTo(0, size.height * (0.12 + band * 0.1));
      for (var x = 0.0; x <= size.width; x += 24) {
        final y =
            size.height * (0.12 + band * 0.1) +
            math.sin(x / 90 + band * 1.7) * 34;
        path.lineTo(x, y);
      }
      path
        ..lineTo(size.width, 0)
        ..lineTo(0, 0)
        ..close();
      canvas.drawPath(
        path,
        Paint()..color = color.withValues(alpha: 0.13 - band * 0.03),
      );
    }
    _glowBlobs(canvas, size, [t.accentSecondary]);
  }

  void _cinematic(Canvas canvas, Size size) {
    final paint = Paint()
      ..shader = RadialGradient(
        center: Alignment.topCenter,
        radius: 1.1,
        colors: [t.accent.withValues(alpha: 0.16), Colors.transparent],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, paint);
    final vignette = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Colors.transparent, Colors.black.withValues(alpha: 0.45)],
        stops: const [0.55, 1],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, vignette);
  }

  void _grid(Canvas canvas, Size size, double step, Color color, double w) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = w;
    for (var x = 0.0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (var y = 0.0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  void _pixelBlocks(Canvas canvas, Size size) {
    final rng = math.Random(42);
    for (var i = 0; i < 26; i++) {
      final color = i.isEven ? t.accent : t.accentSecondary;
      canvas.drawRect(
        Rect.fromLTWH(
          (rng.nextDouble() * size.width / 16).floor() * 16,
          (rng.nextDouble() * size.height / 16).floor() * 16,
          16,
          16,
        ),
        Paint()..color = color.withValues(alpha: 0.10),
      );
    }
  }

  void _paper(Canvas canvas, Size size) {
    final line = Paint()
      ..color = const Color(0xFFB9C7DE).withValues(alpha: 0.55)
      ..strokeWidth = 1;
    for (var y = 36.0; y < size.height; y += 30) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), line);
    }
    canvas.drawLine(
      const Offset(42, 0),
      Offset(42, size.height),
      Paint()
        ..color = const Color(0xFFE2A3A3).withValues(alpha: 0.7)
        ..strokeWidth = 1.4,
    );
  }

  void _rainbow(Canvas canvas, Size size) {
    final paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [for (final c in t.accentGradient) c.withValues(alpha: 0.16)],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, paint);
    _glowBlobs(canvas, size, t.accentGradient);
  }

  void _dots(Canvas canvas, Size size) {
    final paint = Paint()..color = t.border.withValues(alpha: 0.35);
    for (var x = 8.0; x < size.width; x += 18) {
      for (var y = 8.0; y < size.height; y += 18) {
        canvas.drawCircle(Offset(x, y), 1.6, paint);
      }
    }
  }

  void _sparkles(Canvas canvas, Size size) {
    final rng = math.Random(7);
    final paint = Paint()
      ..color = t.accent.withValues(alpha: 0.55)
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 22; i++) {
      final c = Offset(
        rng.nextDouble() * size.width,
        rng.nextDouble() * size.height,
      );
      final r = 4.0 + rng.nextDouble() * 6;
      canvas.drawLine(c + Offset(-r, 0), c + Offset(r, 0), paint);
      canvas.drawLine(c + Offset(0, -r), c + Offset(0, r), paint);
    }
  }

  void _doodles(Canvas canvas, Size size) {
    final rng = math.Random(11);
    final paint = Paint()
      ..color = t.border.withValues(alpha: 0.8)
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    for (var i = 0; i < 14; i++) {
      final c = Offset(
        rng.nextDouble() * size.width,
        rng.nextDouble() * size.height,
      );
      if (i.isEven) {
        // Chaar nok wala taara (cartoon sparkle).
        final path = Path()
          ..moveTo(c.dx, c.dy - 12)
          ..quadraticBezierTo(c.dx, c.dy, c.dx + 12, c.dy)
          ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy + 12)
          ..quadraticBezierTo(c.dx, c.dy, c.dx - 12, c.dy)
          ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy - 12);
        canvas.drawPath(path, paint);
      } else {
        canvas.drawCircle(c, 7, paint);
      }
    }
  }

  void _folderShapes(Canvas canvas, Size size) {
    // Bade rang-birange gole kone par — collections reference jaisa.
    canvas.drawCircle(
      Offset(-size.width * 0.12, size.height * 0.22),
      size.width * 0.34,
      Paint()..color = t.accentSecondary.withValues(alpha: 0.85),
    );
    final path = Path()
      ..moveTo(size.width * 0.55, size.height)
      ..lineTo(size.width, size.height * 0.72)
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = const Color(0xFF7B61FF));
  }


  // ── v5.8 photo themes ke background painter (sab static, halke) ──

  /// PicaVerse: neele-gulabi naram gole, glossy avatar vibe.
  void _avatarBubbles(Canvas canvas, Size size) {
    _glowBlobs(canvas, size, [t.accent, t.accentSecondary, t.accent]);
    final rng = math.Random(21);
    for (var i = 0; i < 16; i++) {
      final c = Offset(rng.nextDouble() * size.width,
          rng.nextDouble() * size.height);
      final r = 8 + rng.nextDouble() * 30;
      final color = i.isEven ? t.accent : t.accentSecondary;
      canvas.drawCircle(c, r,
          Paint()..color = color.withValues(alpha: 0.10));
      canvas.drawCircle(
          c + Offset(-r * 0.3, -r * 0.3),
          r * 0.35,
          Paint()..color = Colors.white.withValues(alpha: 0.35));
    }
  }

  /// VidDown: peeli kirnein upar kone se, video-kit energy.
  void _sunnyRays(Canvas canvas, Size size) {
    final origin = Offset(size.width * 0.92, -size.height * 0.05);
    final paint = Paint()..color = t.accent.withValues(alpha: 0.35);
    for (var i = 0; i < 7; i++) {
      final a1 = math.pi * (0.55 + i * 0.11);
      final a2 = a1 + 0.05;
      final len = size.height * 1.1;
      final path = Path()
        ..moveTo(origin.dx, origin.dy)
        ..lineTo(origin.dx + math.cos(a1) * len,
            origin.dy + math.sin(a1) * len)
        ..lineTo(origin.dx + math.cos(a2) * len,
            origin.dy + math.sin(a2) * len)
        ..close();
      canvas.drawPath(path, paint);
    }
    canvas.drawCircle(origin, size.width * 0.22,
        Paint()..color = t.accentSecondary.withValues(alpha: 0.30));
  }

  /// Neon Buttons: kaale par cyan-violet-pink halo gole.
  void _neonHalo(Canvas canvas, Size size) {
    final spots = [
      Offset(size.width * 0.15, size.height * 0.12),
      Offset(size.width * 0.9, size.height * 0.38),
      Offset(size.width * 0.25, size.height * 0.88),
    ];
    for (var i = 0; i < spots.length; i++) {
      final color = t.accentGradient[i % t.accentGradient.length];
      final radius = size.width * 0.5;
      canvas.drawCircle(
          spots[i],
          radius,
          Paint()
            ..shader = RadialGradient(colors: [
              color.withValues(alpha: 0.26),
              color.withValues(alpha: 0),
            ]).createShader(
                Rect.fromCircle(center: spots[i], radius: radius)));
      canvas.drawCircle(
          spots[i],
          radius * 0.42,
          Paint()
            ..color = color.withValues(alpha: 0.35)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6);
    }
  }

  /// Focus Glass: neela-baingani-gulabi aurora lehrein + bada gola.
  void _auroraGlass(Canvas canvas, Size size) {
    final paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: const [
          Color(0xFF2B5EA8),
          Color(0xFF6D5BD0),
          Color(0xFFE88BB0),
          Color(0xFFF2A65A),
        ],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, paint);
    canvas.drawCircle(
        Offset(size.width * 1.02, size.height * 0.1),
        size.width * 0.42,
        Paint()..color = Colors.white.withValues(alpha: 0.28));
    canvas.drawCircle(
        Offset(-size.width * 0.15, size.height * 0.92),
        size.width * 0.5,
        Paint()..color = const Color(0xFF7FA8FF).withValues(alpha: 0.35));
  }

  /// Zenith: halki lavender dhund, saaf dashboard shanti.
  void _zenithCalm(Canvas canvas, Size size) {
    _glowBlobs(canvas, size, [t.accent]);
    final line = Paint()
      ..color = t.border.withValues(alpha: 0.6)
      ..strokeWidth = 1;
    for (var y = 120.0; y < size.height; y += 120) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), line);
    }
  }

  /// Neo-Brutal: peela-gulabi-baingani bade aakar kone par (photo jaisa).
  void _brutalShapes(Canvas canvas, Size size) {
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height * 0.16),
        Paint()..color = const Color(0xFFFFD400));
    canvas.drawCircle(Offset(size.width * 0.04, size.height * 0.3),
        size.width * 0.3,
        Paint()..color = const Color(0xFFFF5CA8).withValues(alpha: 0.85));
    final path = Path()
      ..moveTo(size.width * 0.45, size.height)
      ..lineTo(size.width, size.height * 0.68)
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = const Color(0xFF7B61FF));
  }

  @override
  bool shouldRepaint(_EffectPainter old) => old.t.id != t.id;
}
