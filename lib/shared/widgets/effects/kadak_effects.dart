import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../design_system/tokens/kadak_tokens.dart';
import '../../providers/app_providers.dart';

/// Kadak Effects Library — har cheez mein motion.
///
/// Rohit ka order: card, button, headline, navigation, hero, popup,
/// download, loading, background, section — sab jagah effect, aur
/// headline chalti rehni chahiye.
///
/// System parametric hai: 12 categories × 14 motion primitives ×
/// 8 directions = 1344 addressable effect variants, har ek asal mein
/// [KadakEffect] se render hota hai (sirf naam ki list nahi).
/// Performance: sirf Transform/Opacity/CustomPaint, koi blur kharcha
/// nahi; looping effects sirf wahi jahan zaroori (marquee, glow,
/// particles) aur intensity/reduced-motion se band ho jate hain.

enum KadakEffectCategory {
  card('Card'),
  button('Button'),
  headline('Headline'),
  navigation('Navigation'),
  hero('Hero'),
  popup('Popup'),
  download('Download'),
  loading('Loading'),
  background('Background'),
  section('Section'),
  icon('Icon'),
  badge('Badge');

  const KadakEffectCategory(this.label);
  final String label;
}

enum KadakMotionPrimitive {
  fade('Fade'),
  slide('Slide'),
  scale('Scale'),
  rotate('Rotate'),
  flip('Flip 3D'),
  bounce('Bounce'),
  elastic('Elastic'),
  glow('Glow Pulse'),
  shimmer('Shimmer Sweep'),
  wave('Wave'),
  pulse('Pulse'),
  shake('Shake'),
  swing('Swing'),
  spiral('Spiral');

  const KadakMotionPrimitive(this.label);
  final String label;

  /// Ye primitives entrance ke baad halka loop bhi karte hain.
  bool get loops =>
      this == KadakMotionPrimitive.glow ||
      this == KadakMotionPrimitive.shimmer ||
      this == KadakMotionPrimitive.pulse ||
      this == KadakMotionPrimitive.wave;
}

enum KadakEffectDirection {
  up('Up'),
  down('Down'),
  left('Left'),
  right('Right'),
  upLeft('Up-Left'),
  upRight('Up-Right'),
  downLeft('Down-Left'),
  downRight('Down-Right');

  const KadakEffectDirection(this.label);
  final String label;

  Offset get vector => switch (this) {
    KadakEffectDirection.up => const Offset(0, 1),
    KadakEffectDirection.down => const Offset(0, -1),
    KadakEffectDirection.left => const Offset(1, 0),
    KadakEffectDirection.right => const Offset(-1, 0),
    KadakEffectDirection.upLeft => const Offset(0.72, 0.72),
    KadakEffectDirection.upRight => const Offset(-0.72, 0.72),
    KadakEffectDirection.downLeft => const Offset(0.72, -0.72),
    KadakEffectDirection.downRight => const Offset(-0.72, -0.72),
  };
}

/// Ek effect variant — category + primitive + direction.
class KadakEffectSpec {
  const KadakEffectSpec(this.category, this.primitive, this.direction);

  final KadakEffectCategory category;
  final KadakMotionPrimitive primitive;
  final KadakEffectDirection direction;

  String get id => '${category.name}.${primitive.name}.${direction.name}';
  String get label => '${category.label} ${primitive.label} ${direction.label}';

  @override
  bool operator ==(Object other) =>
      other is KadakEffectSpec &&
      other.category == category &&
      other.primitive == primitive &&
      other.direction == direction;

  @override
  int get hashCode => Object.hash(category, primitive, direction);
}

class KadakEffectRegistry {
  KadakEffectRegistry._();

  /// Saare variants — 12 × 14 × 8 = 1344.
  static final List<KadakEffectSpec> all = [
    for (final category in KadakEffectCategory.values)
      for (final primitive in KadakMotionPrimitive.values)
        for (final direction in KadakEffectDirection.values)
          KadakEffectSpec(category, primitive, direction),
  ];

  static int get count => all.length;

  static List<KadakEffectSpec> byCategory(KadakEffectCategory category) =>
      all.where((s) => s.category == category).toList();

  /// Index se deterministic variant — list items ko alag-alag effect
  /// dene ke liye (har card ka apna motion, bina random ke).
  static KadakEffectSpec variantFor(KadakEffectCategory category, int index) {
    final pool = byCategory(category);
    return pool[index.abs() % pool.length];
  }
}

/// Kisi bhi widget par registry effect lagata hai — entrance transform
/// + looping primitives ke liye halka loop. Reduced-motion par seedha
/// widget, intensity se duration/amplitude scale hota hai.
class KadakEffect extends ConsumerStatefulWidget {
  const KadakEffect({
    super.key,
    required this.spec,
    required this.child,
    this.index = 0,
    this.tokens,
  });

  final KadakEffectSpec spec;
  final Widget child;
  final int index;
  final KadakTokens? tokens;

  @override
  ConsumerState<KadakEffect> createState() => _KadakEffectState();
}

class _KadakEffectState extends ConsumerState<KadakEffect>
    with TickerProviderStateMixin {
  late final AnimationController _entrance;
  AnimationController? _loop;
  Timer? _delay;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _entrance = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 640),
    );
    if (widget.spec.primitive.loops) {
      _loop = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 2400),
      );
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final settings = ref.read(settingsProvider);
    _reduceMotion =
        settings.reduceMotion || MediaQuery.disableAnimationsOf(context);
    if (_reduceMotion) {
      _entrance.value = 1;
      _loop?.stop();
      return;
    }
    if (_entrance.status == AnimationStatus.dismissed) {
      final intensity = settings.animationIntensity.clamp(0.15, 1.0);
      _entrance.duration = Duration(
        milliseconds: (640 * (1.3 - 0.55 * intensity)).round(),
      );
      final delay = Duration(
        milliseconds: (math.min(widget.index, 10) * 55 * intensity).round(),
      );
      if (delay == Duration.zero) {
        _entrance.forward();
      } else {
        _delay?.cancel();
        _delay = Timer(delay, () {
          if (mounted) _entrance.forward();
        });
      }
      if (_loop != null && !_loop!.isAnimating) _loop!.repeat();
    }
  }

  @override
  void dispose() {
    _delay?.cancel();
    _entrance.dispose();
    _loop?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_reduceMotion) return widget.child;
    final animations = <Listenable>[_entrance, ?_loop];
    return AnimatedBuilder(
      animation: Listenable.merge(animations),
      builder: (context, child) {
        final raw = _entrance.value;
        final t = Curves.easeOutCubic.transform(raw);
        final remaining = 1 - t;
        final dir = widget.spec.direction.vector;
        final loopPhase = _loop?.value ?? 0.0;
        final loopWave = math.sin(loopPhase * math.pi * 2);
        var dx = 0.0;
        var dy = 0.0;
        var scale = 1.0;
        var rotateZ = 0.0;
        var rotateX = 0.0;
        var rotateY = 0.0;
        var opacity = t;

        switch (widget.spec.primitive) {
          case KadakMotionPrimitive.fade:
            opacity = t;
          case KadakMotionPrimitive.slide:
            dx = dir.dx * 56 * remaining;
            dy = dir.dy * 56 * remaining;
          case KadakMotionPrimitive.scale:
            scale = 0.72 + 0.28 * t;
            opacity = (t * 1.5).clamp(0.0, 1.0);
          case KadakMotionPrimitive.rotate:
            rotateZ = (dir.dx == 0 ? 1 : dir.dx.sign) * 0.35 * remaining;
            dy = 18 * remaining;
          case KadakMotionPrimitive.flip:
            rotateY = -1.05 * remaining * (dir.dx < 0 ? -1 : 1);
            rotateX = 0.35 * remaining * dir.dy;
            scale = 1 - 0.08 * remaining;
          case KadakMotionPrimitive.bounce:
            final b = Curves.bounceOut.transform(raw);
            dy = dir.dy * 64 * (1 - b);
            dx = dir.dx * 40 * (1 - b);
            opacity = (t * 1.6).clamp(0.0, 1.0);
          case KadakMotionPrimitive.elastic:
            final e = Curves.elasticOut.transform(raw);
            scale = 0.6 + 0.4 * e.clamp(0.0, 1.12);
            opacity = (t * 1.8).clamp(0.0, 1.0);
          case KadakMotionPrimitive.glow:
            dy = dir.dy * 16 * remaining;
            scale = 1 + 0.012 * loopWave * t;
          case KadakMotionPrimitive.shimmer:
            dx = dir.dx * 24 * remaining;
            dy = dir.dy * 12 * remaining;
          case KadakMotionPrimitive.wave:
            dy = dir.dy * 20 * remaining + 2.4 * loopWave * t;
            rotateZ = 0.008 * loopWave * t;
          case KadakMotionPrimitive.pulse:
            scale = (0.9 + 0.1 * t) * (1 + 0.02 * loopWave * t);
            opacity = (t * 1.5).clamp(0.0, 1.0);
          case KadakMotionPrimitive.shake:
            dx = math.sin(raw * math.pi * 6) * 9 * remaining;
            opacity = (t * 1.6).clamp(0.0, 1.0);
          case KadakMotionPrimitive.swing:
            rotateZ = math.sin(raw * math.pi * 2.4) * 0.16 * remaining;
            dy = 10 * remaining;
          case KadakMotionPrimitive.spiral:
            final angle = remaining * math.pi * 1.6;
            dx = math.cos(angle) * 34 * remaining;
            dy = math.sin(angle) * 34 * remaining;
            rotateZ = 0.5 * remaining;
            scale = 1 - 0.22 * remaining;
        }

        final matrix = Matrix4.identity()
          ..setEntry(3, 2, 0.0011)
          ..translateByDouble(dx, dy, 0, 1)
          ..rotateX(rotateX)
          ..rotateY(rotateY)
          ..rotateZ(rotateZ)
          ..scaleByDouble(scale, scale, 1, 1);

        Widget result = Opacity(
          opacity: opacity.clamp(0.0, 1.0),
          child: Transform(
            transform: matrix,
            alignment: Alignment.center,
            child: child,
          ),
        );

        final tokens = widget.tokens;
        if (tokens != null &&
            widget.spec.primitive == KadakMotionPrimitive.shimmer &&
            _loop != null) {
          result = Stack(
            clipBehavior: Clip.none,
            children: [
              result,
              Positioned.fill(
                child: IgnorePointer(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(tokens.cardRadius),
                    child: CustomPaint(
                      painter: _ShimmerPainter(
                        progress: loopPhase,
                        color: tokens.accent,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        }
        if (tokens != null &&
            widget.spec.primitive == KadakMotionPrimitive.glow &&
            _loop != null) {
          result = DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(tokens.cardRadius),
              boxShadow: [
                BoxShadow(
                  color: tokens.accent.withValues(
                    alpha: 0.16 + 0.14 * (loopWave * 0.5 + 0.5),
                  ),
                  blurRadius: 18 + 8 * (loopWave * 0.5 + 0.5),
                  spreadRadius: 1,
                ),
              ],
            ),
            child: result,
          );
        }
        return RepaintBoundary(child: result);
      },
      child: widget.child,
    );
  }
}

class _ShimmerPainter extends CustomPainter {
  const _ShimmerPainter({required this.progress, required this.color});
  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final bandWidth = size.width * 0.45;
    final x = -bandWidth + (size.width + bandWidth * 2) * progress;
    final rect = Rect.fromLTWH(x, 0, bandWidth, size.height);
    final paint = Paint()
      ..shader = LinearGradient(
        colors: [
          Colors.transparent,
          color.withValues(alpha: 0.20),
          Colors.transparent,
        ],
      ).createShader(rect);
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.rotate(-0.35);
    canvas.translate(-size.width / 2, -size.height / 2);
    canvas.drawRect(
      Rect.fromLTWH(x, -size.height * 0.4, bandWidth, size.height * 1.8),
      paint,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ShimmerPainter old) =>
      old.progress != progress || old.color != color;
}

/// Chalti hui headline — marquee ticker jo rukta nahi.
/// Text do baar jud kar loop banta hai; chhoone par rukta hai taaki
/// padh sakein. Reduced-motion par sthir scrollable text.
class KadakMarquee extends ConsumerStatefulWidget {
  const KadakMarquee({
    super.key,
    required this.text,
    required this.style,
    this.speed = 42,
    this.separator = '   ✦   ',
  });

  final String text;
  final TextStyle style;

  /// Pixels per second (intensity se scale hota hai).
  final double speed;
  final String separator;

  @override
  ConsumerState<KadakMarquee> createState() => _KadakMarqueeState();
}

class _KadakMarqueeState extends ConsumerState<KadakMarquee>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  double _textWidth = 0;
  bool _held = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _measure(BuildContext context) {
    final painter = TextPainter(
      text: TextSpan(
        text: '${widget.text}${widget.separator}',
        style: widget.style,
      ),
      textDirection: Directionality.of(context),
      maxLines: 1,
    )..layout();
    _textWidth = painter.width;
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final reduceMotion =
        settings.reduceMotion || MediaQuery.disableAnimationsOf(context);
    if (reduceMotion || widget.text.trim().isEmpty) {
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Text(widget.text, maxLines: 1, style: widget.style),
      );
    }
    _measure(context);
    final speed = widget.speed * (0.4 + settings.animationIntensity);
    final seconds = _textWidth <= 0 ? 8.0 : _textWidth / speed;
    _controller.duration = Duration(milliseconds: (seconds * 1000).round());
    if (!_held && !_controller.isAnimating) _controller.repeat();

    final segment = Text(
      '${widget.text}${widget.separator}',
      maxLines: 1,
      softWrap: false,
      style: widget.style,
    );
    return Semantics(
      label: widget.text,
      child: ExcludeSemantics(
        child: GestureDetector(
          onTapDown: (_) {
            _held = true;
            _controller.stop();
          },
          onTapUp: (_) {
            _held = false;
            _controller.repeat();
          },
          onTapCancel: () {
            _held = false;
            _controller.repeat();
          },
          child: ClipRect(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, child) {
                final dx = -_textWidth * _controller.value;
                return Transform.translate(
                  offset: Offset(dx, 0),
                  child: OverflowBox(
                    alignment: Alignment.centerLeft,
                    maxWidth: double.infinity,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [segment, segment, segment],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// Button press effect — dabane par scale + glow, chhodne par spring
/// wapas. Asal tap child hi sambhalta hai.
class KadakPressEffect extends ConsumerStatefulWidget {
  const KadakPressEffect({
    super.key,
    required this.child,
    this.tokens,
    this.scaleDown = 0.965,
  });

  final Widget child;
  final KadakTokens? tokens;
  final double scaleDown;

  @override
  ConsumerState<KadakPressEffect> createState() => _KadakPressEffectState();
}

class _KadakPressEffectState extends ConsumerState<KadakPressEffect> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final reduceMotion =
        settings.reduceMotion || MediaQuery.disableAnimationsOf(context);
    if (reduceMotion) return widget.child;
    final tokens = widget.tokens;
    return Listener(
      onPointerDown: (_) => setState(() => _pressed = true),
      onPointerUp: (_) => setState(() => _pressed = false),
      onPointerCancel: (_) => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? widget.scaleDown : 1,
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOutBack,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          decoration: BoxDecoration(
            borderRadius: tokens?.buttonBorderRadius,
            boxShadow: _pressed && tokens != null
                ? [
                    BoxShadow(
                      color: tokens.accent.withValues(alpha: 0.45),
                      blurRadius: 18,
                      spreadRadius: 1,
                    ),
                  ]
                : const [],
          ),
          child: widget.child,
        ),
      ),
    );
  }
}

/// Halka floating motion — hero art, badge, icon ke liye.
class KadakFloating extends ConsumerStatefulWidget {
  const KadakFloating({
    super.key,
    required this.child,
    this.amplitude = 5,
    this.period = const Duration(milliseconds: 2600),
  });

  final Widget child;
  final double amplitude;
  final Duration period;

  @override
  ConsumerState<KadakFloating> createState() => _KadakFloatingState();
}

class _KadakFloatingState extends ConsumerState<KadakFloating>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.period);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final reduceMotion =
        settings.reduceMotion || MediaQuery.disableAnimationsOf(context);
    if (reduceMotion || settings.animationIntensity <= 0.05) {
      _controller.stop();
      return widget.child;
    }
    if (!_controller.isAnimating) _controller.repeat();
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final wave = math.sin(_controller.value * math.pi * 2);
        return Transform.translate(
          offset: Offset(0, wave * widget.amplitude),
          child: Transform.rotate(angle: wave * 0.012, child: child),
        );
      },
      child: widget.child,
    );
  }
}

/// Background particles — halke chamakte bindu dheere upar uthte hain.
/// Sirf ~26 bindu, CustomPaint, intensity 0 par band.
class KadakParticleField extends ConsumerStatefulWidget {
  const KadakParticleField({super.key, required this.tokens, this.count = 26});

  final KadakTokens tokens;
  final int count;

  @override
  ConsumerState<KadakParticleField> createState() => _KadakParticleFieldState();
}

class _KadakParticleFieldState extends ConsumerState<KadakParticleField>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final List<_Particle> _particles;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 18),
    );
    final random = math.Random(42);
    _particles = [
      for (var i = 0; i < widget.count; i++)
        _Particle(
          x: random.nextDouble(),
          y: random.nextDouble(),
          radius: 0.8 + random.nextDouble() * 2.2,
          speed: 0.25 + random.nextDouble() * 0.75,
          phase: random.nextDouble(),
        ),
    ];
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final reduceMotion =
        settings.reduceMotion || MediaQuery.disableAnimationsOf(context);
    if (reduceMotion || settings.animationIntensity <= 0.05) {
      _controller.stop();
      return const SizedBox.shrink();
    }
    if (!_controller.isAnimating) _controller.repeat();
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) => CustomPaint(
          painter: _ParticlePainter(
            progress: _controller.value,
            particles: _particles,
            color: widget.tokens.accent,
            secondary: widget.tokens.accentSecondary,
            intensity: settings.animationIntensity,
          ),
          size: Size.infinite,
        ),
      ),
    );
  }
}

class _Particle {
  const _Particle({
    required this.x,
    required this.y,
    required this.radius,
    required this.speed,
    required this.phase,
  });
  final double x;
  final double y;
  final double radius;
  final double speed;
  final double phase;
}

class _ParticlePainter extends CustomPainter {
  const _ParticlePainter({
    required this.progress,
    required this.particles,
    required this.color,
    required this.secondary,
    required this.intensity,
  });

  final double progress;
  final List<_Particle> particles;
  final Color color;
  final Color secondary;
  final double intensity;

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < particles.length; i++) {
      final p = particles[i];
      final rise = (p.y - progress * p.speed) % 1.0;
      final sway = math.sin((progress + p.phase) * math.pi * 2) * 9;
      final twinkle =
          0.35 +
          0.65 * (0.5 + 0.5 * math.sin((progress * 3 + p.phase) * math.pi * 2));
      final paint = Paint()
        ..color = (i.isEven ? color : secondary).withValues(
          alpha: 0.34 * twinkle * intensity.clamp(0.0, 1.0),
        );
      canvas.drawCircle(
        Offset(p.x * size.width + sway, rise * size.height),
        p.radius,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_ParticlePainter old) => old.progress != progress;
}

/// Loading showcase — ghoomta ring + uchhalte bindu + shimmer bar.
/// Asal loading state mein hi dikhta hai, fake progress nahi.
class KadakLoadingShowcase extends ConsumerStatefulWidget {
  const KadakLoadingShowcase({super.key, required this.tokens, this.label});

  final KadakTokens tokens;
  final String? label;

  @override
  ConsumerState<KadakLoadingShowcase> createState() =>
      _KadakLoadingShowcaseState();
}

class _KadakLoadingShowcaseState extends ConsumerState<KadakLoadingShowcase>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final reduceMotion =
        settings.reduceMotion || MediaQuery.disableAnimationsOf(context);
    if (!reduceMotion && !_controller.isAnimating) _controller.repeat();
    if (reduceMotion) _controller.stop();
    final tokens = widget.tokens;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final t = _controller.value;
            return SizedBox(
              width: 84,
              height: 84,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Transform.rotate(
                    angle: t * math.pi * 2,
                    child: CustomPaint(
                      size: const Size(84, 84),
                      painter: _LoadingRingPainter(
                        color: tokens.accent,
                        secondary: tokens.accentSecondary,
                      ),
                    ),
                  ),
                  for (var i = 0; i < 3; i++)
                    Transform.translate(
                      offset: Offset(
                        (i - 1) * 16.0,
                        -6 * math.max(0, math.sin((t + i / 3) * math.pi * 2)),
                      ),
                      child: Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            colors: tokens.accentGradient,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: tokens.accent.withValues(alpha: 0.5),
                              blurRadius: 8,
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
        if (widget.label != null) ...[
          const SizedBox(height: 14),
          Text(
            widget.label!,
            style: TextStyle(
              color: tokens.textSecondary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ],
    );
  }
}

class _LoadingRingPainter extends CustomPainter {
  const _LoadingRingPainter({required this.color, required this.secondary});
  final Color color;
  final Color secondary;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..shader = SweepGradient(
        colors: [Colors.transparent, color, secondary, Colors.transparent],
        stops: const [0, 0.45, 0.8, 1],
      ).createShader(rect);
    canvas.drawArc(rect.deflate(3), 0, math.pi * 1.7, false, paint);
  }

  @override
  bool shouldRepaint(_LoadingRingPainter old) =>
      old.color != color || old.secondary != secondary;
}

/// Section reveal — heading/content stagger ke saath aata hai.
class KadakSectionReveal extends StatelessWidget {
  const KadakSectionReveal({
    super.key,
    required this.child,
    this.index = 0,
    this.tokens,
  });

  final Widget child;
  final int index;
  final KadakTokens? tokens;

  @override
  Widget build(BuildContext context) {
    return KadakEffect(
      spec: KadakEffectRegistry.variantFor(
        KadakEffectCategory.section,
        index * 7 + 3,
      ),
      index: index,
      tokens: tokens,
      child: child,
    );
  }
}

/// Animated headline — 12 styles, marquee mein headline chalti rehti
/// hai. Section headings aur greeting par lagta hai.
class KadakAnimatedHeadline extends ConsumerStatefulWidget {
  const KadakAnimatedHeadline({
    super.key,
    required this.title,
    required this.tokens,
    required this.style,
    this.base,
  });

  final String title;
  final KadakTokens tokens;
  final KadakHeadlineStyle style;
  final TextStyle? base;

  @override
  ConsumerState<KadakAnimatedHeadline> createState() =>
      _KadakAnimatedHeadlineState();
}

class _KadakAnimatedHeadlineState extends ConsumerState<KadakAnimatedHeadline>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  bool get _animated =>
      widget.style == KadakHeadlineStyle.waveLetters ||
      widget.style == KadakHeadlineStyle.gradientShift ||
      widget.style == KadakHeadlineStyle.typewriter ||
      widget.style == KadakHeadlineStyle.bounceLetters ||
      widget.style == KadakHeadlineStyle.glowPulse ||
      widget.style == KadakHeadlineStyle.underlineDraw;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  TextStyle _styleFor(double phase) {
    final tokens = widget.tokens;
    final base = widget.base;
    final size = base?.fontSize ?? 19;
    return switch (widget.style) {
      KadakHeadlineStyle.bold => (base ?? const TextStyle()).copyWith(
        fontWeight: FontWeight.w900,
      ),
      KadakHeadlineStyle.serif => (base ?? const TextStyle()).copyWith(
        fontFamily: 'serif',
        fontWeight: FontWeight.w700,
        letterSpacing: 0.2,
      ),
      KadakHeadlineStyle.neonGlow => (base ?? const TextStyle()).copyWith(
        fontWeight: FontWeight.w900,
        color: tokens.accent,
        shadows: [
          Shadow(color: tokens.accent.withValues(alpha: 0.8), blurRadius: 14),
          Shadow(
            color: tokens.accentSecondary.withValues(alpha: 0.6),
            blurRadius: 26,
          ),
        ],
      ),
      KadakHeadlineStyle.outline => TextStyle(
        fontSize: size,
        fontWeight: FontWeight.w900,
        letterSpacing: 0.6,
        foreground: Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.3
          ..color = tokens.textPrimary,
      ),
      KadakHeadlineStyle.marker => (base ?? const TextStyle()).copyWith(
        fontWeight: FontWeight.w900,
        color: tokens.isLight ? tokens.textPrimary : tokens.onAccent,
      ),
      KadakHeadlineStyle.marquee => (base ?? const TextStyle()).copyWith(
        fontWeight: FontWeight.w900,
        color: tokens.accent,
      ),
      KadakHeadlineStyle.waveLetters ||
      KadakHeadlineStyle.bounceLetters ||
      KadakHeadlineStyle.typewriter => (base ?? const TextStyle()).copyWith(
        fontWeight: FontWeight.w900,
      ),
      KadakHeadlineStyle.gradientShift => (base ?? const TextStyle()).copyWith(
        fontWeight: FontWeight.w900,
        foreground: Paint()
          ..shader = LinearGradient(
            colors: [tokens.accent, tokens.accentSecondary, tokens.accent],
            stops: [0, 0.5, 1],
            begin: Alignment(-1 + phase * 2, 0),
            end: Alignment(1 + phase * 2, 0),
          ).createShader(const Rect.fromLTWH(0, 0, 320, 40)),
      ),
      KadakHeadlineStyle.glowPulse => (base ?? const TextStyle()).copyWith(
        fontWeight: FontWeight.w900,
        color: tokens.accent,
        shadows: [
          Shadow(
            color: tokens.accent.withValues(
              alpha: 0.45 + 0.45 * (0.5 + 0.5 * math.sin(phase * math.pi * 2)),
            ),
            blurRadius: 10 + 14 * (0.5 + 0.5 * math.sin(phase * math.pi * 2)),
          ),
        ],
      ),
      KadakHeadlineStyle.underlineDraw => (base ?? const TextStyle()).copyWith(
        fontWeight: FontWeight.w900,
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final reduceMotion =
        settings.reduceMotion || MediaQuery.disableAnimationsOf(context);
    final tokens = widget.tokens;

    if (widget.style == KadakHeadlineStyle.marquee && !reduceMotion) {
      // Headline chalti rehti hai — Rohit ka order.
      return SizedBox(
        height: (widget.base?.fontSize ?? 19) * 1.35,
        child: KadakMarquee(text: widget.title, style: _styleFor(0), speed: 34),
      );
    }
    if (!_animated || reduceMotion) {
      final text = Text(
        widget.title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: _styleFor(0),
      );
      if (widget.style != KadakHeadlineStyle.marker) return text;
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(
          color: tokens.accent,
          borderRadius: BorderRadius.circular(6),
          boxShadow: tokens.hardShadow ? tokens.shadow() : null,
        ),
        child: text,
      );
    }
    if (!_controller.isAnimating) _controller.repeat();
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final phase = _controller.value;
        switch (widget.style) {
          case KadakHeadlineStyle.waveLetters:
          case KadakHeadlineStyle.bounceLetters:
            final bounce = widget.style == KadakHeadlineStyle.bounceLetters;
            return Semantics(
              label: widget.title,
              child: ExcludeSemantics(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var i = 0; i < widget.title.length; i++)
                      Transform.translate(
                        offset: Offset(
                          0,
                          bounce
                              ? -5 *
                                    math
                                        .max(
                                          0,
                                          math.sin(
                                            (phase + i * 0.06) * math.pi * 2,
                                          ),
                                        )
                                        .toDouble()
                              : 3 * math.sin((phase + i * 0.08) * math.pi * 2),
                        ),
                        child: Text(
                          widget.title[i],
                          maxLines: 1,
                          style: _styleFor(phase),
                        ),
                      ),
                  ],
                ),
              ),
            );
          case KadakHeadlineStyle.typewriter:
            final count = (phase * (widget.title.length + 6)).floor().clamp(
              0,
              widget.title.length,
            );
            return Text(
              '${widget.title.substring(0, count)}▌',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: _styleFor(phase),
            );
          case KadakHeadlineStyle.underlineDraw:
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  widget.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _styleFor(phase),
                ),
                const SizedBox(height: 3),
                FractionallySizedBox(
                  widthFactor: Curves.easeInOut
                      .transform(phase < 0.5 ? phase * 2 : (1 - phase) * 2)
                      .clamp(0.04, 1.0),
                  child: Container(
                    height: 3,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: tokens.accentGradient),
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
              ],
            );
          default:
            return Text(
              widget.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: _styleFor(phase),
            );
        }
      },
    );
  }
}
