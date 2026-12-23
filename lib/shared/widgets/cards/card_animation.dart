import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../design_system/tokens/kadak_tokens.dart';
import '../../providers/app_providers.dart';

/// Rohit ke bheje 10 animation reference videos se liye card styles.
///
/// Har style sirf entrance nahi hai — press par halka 3D tilt bhi milta
/// hai (reduced-motion par band). Animation hamesha asal card par lagta
/// hai, data ya tap behaviour kabhi nahi badalta.
class AnimatedKadakCard extends ConsumerStatefulWidget {
  const AnimatedKadakCard({
    super.key,
    required this.tokens,
    required this.child,
    this.index = 0,
    this.styleOverride,
  });

  final KadakTokens tokens;
  final Widget child;

  /// List mein position — staggered entrance ke liye (8 ke baad cap).
  final int index;

  /// Settings preview ke liye; null ho toh user ki saved choice.
  final KadakCardAnimationStyle? styleOverride;

  @override
  ConsumerState<AnimatedKadakCard> createState() => _AnimatedKadakCardState();
}

class _AnimatedKadakCardState extends ConsumerState<AnimatedKadakCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  Timer? _delayTimer;
  Offset _tilt = Offset.zero;
  bool _pressed = false;
  bool _reduceMotion = false;

  KadakCardAnimationStyle get _style =>
      widget.styleOverride ?? ref.read(settingsProvider).cardAnimationStyle;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 720),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final settings = ref.read(settingsProvider);
    _reduceMotion =
        settings.reduceMotion || MediaQuery.disableAnimationsOf(context);
    if (_controller.status == AnimationStatus.dismissed) {
      _play();
    }
  }

  @override
  void didUpdateWidget(AnimatedKadakCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Style badla toh naya animation turant dikhao — Settings mein
    // select karte hi preview aur cards replay hote hain.
    if (oldWidget.styleOverride != widget.styleOverride) _play();
  }

  void _play() {
    _delayTimer?.cancel();
    if (_reduceMotion) {
      _controller.value = 1;
      return;
    }
    final settings = ref.read(settingsProvider);
    final intensity = settings.animationIntensity.clamp(0.2, 1.0);
    _controller.duration = Duration(
      milliseconds: (720 * (1.25 - 0.45 * intensity)).round(),
    );
    _controller.value = 0;
    final delay = Duration(
      milliseconds: (math.min(widget.index, 8) * 70 * intensity).round(),
    );
    if (delay == Duration.zero) {
      _controller.forward();
    } else {
      _delayTimer = Timer(delay, () {
        if (mounted) _controller.forward();
      });
    }
  }

  @override
  void dispose() {
    _delayTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _updateTilt(PointerEvent event) {
    if (_reduceMotion) return;
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return;
    final local = box.globalToLocal(event.position);
    final dx = (local.dx / box.size.width - 0.5).clamp(-0.5, 0.5);
    final dy = (local.dy / box.size.height - 0.5).clamp(-0.5, 0.5);
    setState(() {
      _pressed = true;
      _tilt = Offset(dx, dy);
    });
  }

  void _resetTilt() {
    if (!_pressed && _tilt == Offset.zero) return;
    setState(() {
      _pressed = false;
      _tilt = Offset.zero;
    });
  }

  @override
  Widget build(BuildContext context) {
    // Saved style badalte hi har card naya animation replay karta hai.
    ref.listen(settingsProvider.select((s) => s.cardAnimationStyle), (
      previous,
      next,
    ) {
      if (previous != null &&
          previous != next &&
          widget.styleOverride == null) {
        _play();
      }
    });
    final style = _style;
    return Listener(
      onPointerDown: _updateTilt,
      onPointerMove: _updateTilt,
      onPointerUp: (_) => _resetTilt(),
      onPointerCancel: (_) => _resetTilt(),
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          final t = Curves.easeOutCubic.transform(_controller.value);
          final remaining = 1 - t;
          final sign = widget.index.isEven ? 1.0 : -1.0;
          var dx = 0.0;
          var dy = 0.0;
          var scale = 1.0;
          var rotateZ = 0.0;
          var rotateX = 0.0;
          var rotateY = 0.0;
          var opacity = t;

          switch (style) {
            case KadakCardAnimationStyle.stackSwipe:
              // Magazine/widget card stack — side se ghumta hua aata hai.
              dx = sign * 72 * remaining;
              dy = 18 * remaining;
              rotateZ = sign * 0.09 * remaining;
              rotateY = -sign * 0.35 * remaining;
              scale = 1 - 0.10 * remaining;
            case KadakCardAnimationStyle.walletFan:
              // Wallet se cards pankhe ki tarah upar nikalte hain.
              dy = 64 * remaining;
              rotateZ = (widget.index % 5 - 2) * 0.035 * remaining;
              scale = 1 - 0.06 * remaining;
            case KadakCardAnimationStyle.scatterGrid:
              // Bikhre tilted cards apni grid jagah par jamte hain.
              const offsets = [
                Offset(-54, -30),
                Offset(46, -38),
                Offset(-38, 42),
                Offset(58, 26),
                Offset(-62, 8),
                Offset(34, -52),
              ];
              final offset = offsets[widget.index % offsets.length];
              dx = offset.dx * remaining;
              dy = offset.dy * remaining;
              rotateZ = sign * 0.16 * remaining;
              scale = 1 - 0.14 * remaining;
            case KadakCardAnimationStyle.diagonalCascade:
              // Diagonal 3D cascade — tedha jhuka hua neeche sarakta hai.
              dx = 44 * remaining;
              dy = -52 * remaining;
              rotateZ = -0.10 * remaining;
              rotateX = 0.38 * remaining;
              scale = 1 - 0.08 * remaining;
            case KadakCardAnimationStyle.flip3d:
              // Page flip — upar wale kinare se 3D mein khulta hai.
              rotateX = -1.15 * remaining;
              dy = 26 * remaining;
              scale = 1 - 0.05 * remaining;
            case KadakCardAnimationStyle.cubeRotate:
              // Cube ka side ghoom kar saamne aata hai.
              rotateY = -1.05 * remaining;
              dx = 30 * remaining;
              scale = 1 - 0.10 * remaining;
            case KadakCardAnimationStyle.neonTrace:
              // Card halka ubharta hai, kinare par neon roshni daudti hai.
              dy = 14 * remaining;
              scale = 1 - 0.035 * remaining;
            case KadakCardAnimationStyle.orbitSparkle:
              // Icon se card banta hai, chaaron or chamak ghoomti hai.
              final bounce = Curves.elasticOut.transform(_controller.value);
              scale = 0.62 + 0.38 * bounce.clamp(0.0, 1.08);
              dy = 20 * remaining;
              opacity = (t * 1.6).clamp(0.0, 1.0);
            case KadakCardAnimationStyle.morphExpand:
              // Chhota bookmark/icon phool kar poora card ban jata hai.
              final bounce = Curves.easeOutBack.transform(_controller.value);
              scale = 0.55 + 0.45 * bounce;
              rotateZ = -0.06 * remaining;
              opacity = (t * 1.8).clamp(0.0, 1.0);
            case KadakCardAnimationStyle.tiltPress:
              dy = 22 * remaining;
              rotateX = 0.22 * remaining;
              scale = 1 - 0.04 * remaining;
            case KadakCardAnimationStyle.slideUp:
              dy = 72 * remaining;
              scale = 1 - 0.05 * remaining;
            case KadakCardAnimationStyle.slideDown:
              dy = -72 * remaining;
              scale = 1 - 0.05 * remaining;
            case KadakCardAnimationStyle.zoomIn:
              final z = Curves.easeOutBack.transform(_controller.value);
              scale = 0.45 + 0.55 * z;
              opacity = (t * 1.7).clamp(0.0, 1.0);
            case KadakCardAnimationStyle.bounceDrop:
              final b = Curves.bounceOut.transform(_controller.value);
              dy = -90 * (1 - b);
              opacity = (t * 1.8).clamp(0.0, 1.0);
            case KadakCardAnimationStyle.swingIn:
              rotateZ =
                  math.sin(_controller.value * math.pi * 2.6) *
                  0.18 *
                  remaining;
              dy = 26 * remaining;
            case KadakCardAnimationStyle.spiralIn:
              final angle = remaining * math.pi * 1.8;
              dx = math.cos(angle) * 42 * remaining;
              dy = math.sin(angle) * 42 * remaining;
              rotateZ = 0.55 * remaining;
              scale = 1 - 0.24 * remaining;
            case KadakCardAnimationStyle.waveIn:
              dy =
                  34 * remaining +
                  math.sin(_controller.value * math.pi * 3) * 10 * remaining;
              rotateZ =
                  math.sin(_controller.value * math.pi * 2) * 0.05 * remaining;
            case KadakCardAnimationStyle.glitchIn:
              dx = math.sin(_controller.value * math.pi * 14) * 7 * remaining;
              dy = math.cos(_controller.value * math.pi * 11) * 4 * remaining;
              opacity = _controller.value < 0.85 ? (0.45 + 0.55 * t) : 1;
            case KadakCardAnimationStyle.curtainOpen:
              rotateY = -0.9 * remaining;
              dx = -34 * remaining;
              scale = 1 - 0.06 * remaining;
            case KadakCardAnimationStyle.heartbeat:
              final beat = math.sin(_controller.value * math.pi * 4);
              scale = (0.88 + 0.12 * t) * (1 + 0.045 * beat.abs() * remaining);
              opacity = (t * 1.6).clamp(0.0, 1.0);
          }

          final matrix = Matrix4.identity()
            ..setEntry(3, 2, 0.0011)
            ..translateByDouble(dx, dy, 0, 1)
            ..rotateX(rotateX - _tilt.dy * 0.16)
            ..rotateY(rotateY + _tilt.dx * 0.20)
            ..rotateZ(rotateZ)
            ..scaleByDouble(
              scale * (_pressed ? 0.985 : 1),
              scale * (_pressed ? 0.985 : 1),
              1,
              1,
            );

          Widget result = Opacity(
            opacity: opacity.clamp(0.0, 1.0),
            child: Transform(
              transform: matrix,
              alignment: Alignment.center,
              child: child,
            ),
          );

          if (style == KadakCardAnimationStyle.neonTrace &&
              !_reduceMotion &&
              _controller.value < 1) {
            result = Stack(
              clipBehavior: Clip.none,
              children: [
                result,
                Positioned.fill(
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: _NeonTracePainter(
                        progress: _controller.value,
                        color: widget.tokens.accent,
                        secondary: widget.tokens.accentSecondary,
                        radius: widget.tokens.cardRadius,
                      ),
                    ),
                  ),
                ),
              ],
            );
          }
          if (style == KadakCardAnimationStyle.orbitSparkle &&
              !_reduceMotion &&
              _controller.value > 0.05 &&
              _controller.value < 1) {
            result = Stack(
              clipBehavior: Clip.none,
              children: [
                result,
                for (var i = 0; i < 3; i++)
                  _OrbitSparkle(
                    progress: _controller.value,
                    phase: i / 3,
                    color: i.isEven
                        ? widget.tokens.accent
                        : widget.tokens.accentSecondary,
                  ),
              ],
            );
          }
          return RepaintBoundary(child: result);
        },
        child: widget.child,
      ),
    );
  }
}

class _OrbitSparkle extends StatelessWidget {
  const _OrbitSparkle({
    required this.progress,
    required this.phase,
    required this.color,
  });

  final double progress;
  final double phase;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final angle = (progress + phase) * math.pi * 2;
    return Positioned.fill(
      child: IgnorePointer(
        child: Align(
          alignment: Alignment(math.cos(angle) * 0.92, math.sin(angle) * 0.92),
          child: Opacity(
            opacity: math.sin(progress * math.pi).clamp(0.0, 1.0),
            child: Icon(Icons.auto_awesome, size: 17, color: color),
          ),
        ),
      ),
    );
  }
}

/// Card ke kinare par daudti neon roshni (reference video jaisi).
class _NeonTracePainter extends CustomPainter {
  const _NeonTracePainter({
    required this.progress,
    required this.color,
    required this.secondary,
    required this.radius,
  });

  final double progress;
  final Color color;
  final Color secondary;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(rect.deflate(1), Radius.circular(radius)),
      );
    for (final metric in path.computeMetrics()) {
      final head = metric.length * progress;
      final tail = math.max(0.0, head - metric.length * 0.34);
      final segment = metric.extractPath(tail, head);
      final glow = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round
        ..color = secondary.withValues(alpha: 0.45)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7);
      final line = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round
        ..color = color;
      canvas.drawPath(segment, glow);
      canvas.drawPath(segment, line);
    }
  }

  @override
  bool shouldRepaint(_NeonTracePainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.color != color ||
      oldDelegate.secondary != secondary ||
      oldDelegate.radius != radius;
}

/// Settings selector ke liye chhota live preview card.
class KadakCardAnimationPreview extends StatelessWidget {
  const KadakCardAnimationPreview({
    super.key,
    required this.tokens,
    required this.style,
  });

  final KadakTokens tokens;
  final KadakCardAnimationStyle style;

  @override
  Widget build(BuildContext context) {
    return AnimatedKadakCard(
      tokens: tokens,
      styleOverride: style,
      child: Container(
        width: 92,
        height: 62,
        padding: const EdgeInsets.all(9),
        decoration: BoxDecoration(
          color: tokens.surfaceRaised,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: tokens.accent.withValues(alpha: 0.65)),
          boxShadow: tokens.shadow(),
        ),
        child: Row(
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: tokens.accentGradient),
                borderRadius: BorderRadius.circular(9),
              ),
              child: Icon(Icons.apps, size: 18, color: tokens.onAccent),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    height: 7,
                    decoration: BoxDecoration(
                      color: tokens.textPrimary.withValues(alpha: 0.85),
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    width: 34,
                    height: 7,
                    decoration: BoxDecoration(
                      color: tokens.accent,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
