import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/configuration/app_config.dart';
import '../../design_system/tokens/kadak_tokens.dart';
import '../social/social_artwork_data.dart';

/// Cinematic launch — 3 second splash, phir Instagram → YouTube →
/// Telegram social cards 3D flip ke saath, phir home. Ek session mein
/// ek hi baar; fresh launch par dobara. Existing theme/navigation/
/// auth/download bilkul nahi badla gaya.

const _lime = Color(0xFFA7F000);
const _crimson = Color(0xFFFF243D);
const _bg = Color(0xFF050507);

/// Splash ka ek hi AnimationController — saari timing isi se.
class SplashAnimationController {
  SplashAnimationController(TickerProvider vsync)
    : controller = AnimationController(
        vsync: vsync,
        duration: KadakSplashScreen.duration,
      );

  final AnimationController controller;

  /// [startMs]–[endMs] window ki 0..1 progress, easeOutCubic ke saath.
  double window(int startMs, int endMs) {
    final t = controller.value * KadakSplashScreen.duration.inMilliseconds;
    final raw = ((t - startMs) / (endMs - startMs)).clamp(0.0, 1.0);
    return Curves.easeOutCubic.transform(raw);
  }

  Future<void> play() async {
    try {
      await controller.forward().orCancel;
    } on TickerCanceled {
      // Screen band — chup chaap ruk jao.
    }
  }

  void dispose() => controller.dispose();
}

/// 3-second cinematic splash. Timeline exact:
/// 0–300 black+glow, 300–650 particles, 650–1100 logo,
/// 1100–1550 Rauba Bhai, 1550–1950 energy ring, 1950–2350 title
/// sweep, 2350–2700 loading particles, 2700–3000 fade/scale out.
class KadakSplashScreen extends StatefulWidget {
  const KadakSplashScreen({
    super.key,
    required this.onComplete,
    this.reduceMotion = false,
  });

  static const duration = Duration(milliseconds: 3000);

  final VoidCallback onComplete;
  final bool reduceMotion;

  @override
  State<KadakSplashScreen> createState() => _KadakSplashScreenState();
}

class _KadakSplashScreenState extends State<KadakSplashScreen>
    with SingleTickerProviderStateMixin {
  late final SplashAnimationController _splash;
  bool _completed = false;

  @override
  void initState() {
    super.initState();
    _splash = SplashAnimationController(this);
    // Social card artwork pehle se decode — flip ke time jhatka nahi.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      for (final card in SocialPopupSequence.cards) {
        precacheImage(MemoryImage(card.artworkBytes), context);
      }
    });
    _splash.play().then((_) {
      if (!mounted || _completed) return;
      _completed = true;
      widget.onComplete();
    });
  }

  @override
  void dispose() {
    _splash.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = widget.reduceMotion;
    return Scaffold(
      backgroundColor: _bg,
      body: AnimatedBuilder(
        animation: _splash.controller,
        builder: (context, _) {
          // Reduced motion: movement nahi, final state halke fade se.
          double w(int a, int b) => reduce
              ? Curves.easeOut.transform(
                  (_splash.controller.value * 3).clamp(0.0, 1.0),
                )
              : _splash.window(a, b);
          final glow = w(0, 300);
          final particles = w(300, 650);
          final logo = w(650, 1100);
          final mascot = w(1100, 1550);
          final ring = w(1550, 1950);
          final title = w(1950, 2350);
          final loader = w(2350, 2700);
          final exit = reduce ? 0.0 : _splash.window(2700, 3000);
          final progress = _splash.controller.value;
          return Opacity(
            opacity: 1 - exit,
            child: Transform.scale(
              scale: 1 - 0.04 * exit,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: Alignment.center,
                        radius: 1.15,
                        colors: [
                          _crimson.withValues(alpha: 0.20 * glow),
                          _lime.withValues(alpha: 0.12 * glow),
                          _bg,
                        ],
                        stops: const [0, 0.45, 1],
                      ),
                    ),
                  ),
                  if (!reduce)
                    CustomPaint(
                      painter: _SplashParticlesPainter(
                        progress: progress,
                        opacity: particles,
                      ),
                    ),
                  Center(
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: 196,
                            height: 196,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                Transform.rotate(
                                  angle: reduce ? 0 : ring * math.pi * 2,
                                  child: CustomPaint(
                                    size: const Size(196, 196),
                                    painter: _EnergyRingPainter(ring),
                                  ),
                                ),
                                Opacity(
                                  opacity: logo,
                                  child: Transform.scale(
                                    scale: reduce ? 1 : 0.5 + 0.5 * logo,
                                    child: Container(
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(30),
                                        boxShadow: [
                                          BoxShadow(
                                            color: _lime.withValues(
                                              alpha: 0.45 * logo,
                                            ),
                                            blurRadius: 42,
                                          ),
                                        ],
                                      ),
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(30),
                                        child: Image.asset(
                                          KadakAssets.logo,
                                          width: 116,
                                          height: 116,
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, _, _) =>
                                              const SizedBox(
                                                width: 116,
                                                height: 116,
                                                child: Center(
                                                  child: Text(
                                                    'K',
                                                    style: TextStyle(
                                                      color: _lime,
                                                      fontSize: 64,
                                                      fontWeight:
                                                          FontWeight.w900,
                                                      fontStyle:
                                                          FontStyle.italic,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 6),
                          // Rauba Bhai — asal mascot art, 3D scale+fade entry.
                          Opacity(
                            opacity: mascot,
                            child: Transform(
                              alignment: Alignment.center,
                              transform: Matrix4.identity()
                                ..setEntry(3, 2, 0.0012)
                                ..rotateY(reduce ? 0 : -0.5 * (1 - mascot))
                                ..scaleByDouble(
                                  reduce ? 1 : 0.7 + 0.3 * mascot,
                                  reduce ? 1 : 0.7 + 0.3 * mascot,
                                  1,
                                  1,
                                ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(22),
                                child: Image.asset(
                                  KadakAssets.character(1),
                                  width: 92,
                                  height: 92,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) =>
                                      const SizedBox.shrink(),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Opacity(
                            opacity: title,
                            child: ShaderMask(
                              shaderCallback: (bounds) {
                                final sweep = reduce ? 1.0 : title;
                                return LinearGradient(
                                  begin: Alignment(-1 + 2 * sweep, 0),
                                  end: Alignment(1 + 2 * sweep, 0),
                                  colors: const [
                                    Colors.white,
                                    _lime,
                                    Colors.white,
                                  ],
                                  stops: const [0.35, 0.5, 0.65],
                                ).createShader(bounds);
                              },
                              child: const Text(
                                'KADAK STORE',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 34,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 2.4,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Opacity(
                            opacity: title,
                            child: const Text(
                              'BY TECH KADAK',
                              style: TextStyle(
                                color: Color(0xFFB8C5B5),
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 3,
                              ),
                            ),
                          ),
                          const SizedBox(height: 30),
                          SizedBox(
                            width: 190,
                            child: Opacity(
                              opacity: loader,
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(999),
                                child: LinearProgressIndicator(
                                  value: loader,
                                  minHeight: 4,
                                  backgroundColor: const Color(0xFF1A2417),
                                  color: _lime,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _SplashParticlesPainter extends CustomPainter {
  _SplashParticlesPainter({required this.progress, required this.opacity});

  final double progress;
  final double opacity;

  @override
  void paint(Canvas canvas, Size size) {
    if (opacity <= 0) return;
    final random = math.Random(7);
    for (var i = 0; i < 46; i++) {
      final seedX = random.nextDouble();
      final seedY = random.nextDouble();
      final speed = 0.4 + random.nextDouble();
      final y = ((seedY - progress * 0.12 * speed) % 1.0) * size.height;
      final color = i.isEven ? _lime : _crimson;
      canvas.drawCircle(
        Offset(seedX * size.width, y < 0 ? y + size.height : y),
        1 + random.nextDouble() * 1.9,
        Paint()..color = color.withValues(alpha: 0.55 * opacity),
      );
    }
    // Energy streaks — halki diagonal lines.
    final streak = Paint()
      ..color = _lime.withValues(alpha: 0.18 * opacity)
      ..strokeWidth = 1.4;
    for (var i = 0; i < 6; i++) {
      final x = (i / 6 + progress * 0.25) % 1.2 * size.width;
      canvas.drawLine(
        Offset(x, size.height * (0.15 + i * 0.13)),
        Offset(x - 46, size.height * (0.15 + i * 0.13) + 18),
        streak,
      );
    }
  }

  @override
  bool shouldRepaint(_SplashParticlesPainter old) =>
      old.progress != progress || old.opacity != opacity;
}

class _EnergyRingPainter extends CustomPainter {
  _EnergyRingPainter(this.progress);
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;
    final rect = Offset.zero & size;
    canvas.drawArc(
      rect.deflate(4),
      -math.pi / 2,
      math.pi * 2 * progress,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5
        ..strokeCap = StrokeCap.round
        ..color = _lime.withValues(alpha: 0.9),
    );
    canvas.drawArc(
      rect.deflate(13),
      math.pi / 2,
      -math.pi * 2 * progress,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..color = _crimson.withValues(alpha: 0.75),
    );
  }

  @override
  bool shouldRepaint(_EnergyRingPainter old) => old.progress != progress;
}

/// Social link sirf https wala khulega — galat scheme ignore.
bool isSafeSocialUrl(String value) {
  final uri = Uri.tryParse(value.trim());
  return uri != null && uri.scheme == 'https' && uri.host.isNotEmpty;
}

/// Official app pehle (externalApplication), na ho toh browser fallback
/// url_launcher khud karta hai. Double-tap guard caller ke paas hai.
abstract final class SocialLinkLauncher {
  static Future<bool> open(String url) async {
    if (!isSafeSocialUrl(url)) return false;
    try {
      return await launchUrl(
        Uri.parse(url.trim()),
        mode: LaunchMode.externalApplication,
      );
    } catch (_) {
      return false;
    }
  }
}

class SocialCardSpec {
  const SocialCardSpec({
    required this.name,
    required this.ctaLabel,
    required this.url,
    required this.artworkBase64,
  });

  final String name;
  final String ctaLabel;
  final String url;
  final String artworkBase64;

  Uint8List get artworkBytes => base64Decode(artworkBase64);
}

/// 3D Y-axis flip — andar -90°→0° (700ms easeOutCubic), bahar
/// 0°→90° (450ms), scale .85↔1, opacity 0↔1, Matrix4 perspective.
class SocialFlipTransition extends StatelessWidget {
  const SocialFlipTransition({
    super.key,
    required this.progress,
    required this.exiting,
    required this.reduceMotion,
    required this.child,
  });

  static const enterDuration = Duration(milliseconds: 700);
  static const exitDuration = Duration(milliseconds: 450);

  /// 0 = band, 1 = poora khula (enter) / poora band (exit).
  final double progress;
  final bool exiting;
  final bool reduceMotion;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final raw = progress.clamp(0.0, 1.0);
    final t = exiting
        ? Curves.easeInCubic.transform(raw)
        : Curves.easeOutCubic.transform(raw);
    if (reduceMotion) {
      return Opacity(opacity: exiting ? 1 - t : t, child: child);
    }
    final angle = exiting ? math.pi / 2 * t : -math.pi / 2 * (1 - t);
    final scale = exiting ? 1 - 0.15 * t : 0.85 + 0.15 * t;
    final matrix = Matrix4.identity()
      ..setEntry(3, 2, 0.0012)
      ..rotateY(angle);
    return Opacity(
      opacity: exiting ? 1 - t : t,
      child: Transform(
        alignment: Alignment.center,
        transform: matrix,
        child: Transform.scale(scale: scale, child: child),
      ),
    );
  }
}

/// Session mein ek hi baar sequence. Dismissal permanent save nahi.
abstract final class SocialPopupController {
  static bool _shownThisSession = false;

  static void resetForTest() => _shownThisSession = false;

  static bool get shownThisSession => _shownThisSession;

  static Future<bool> showIfNeeded(
    BuildContext context, {
    required KadakTokens tokens,
    bool reduceMotion = false,
  }) async {
    if (_shownThisSession || !context.mounted) return false;
    _shownThisSession = true;
    await showGeneralDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierLabel: 'Tech Kadak social',
      barrierColor: Colors.transparent,
      transitionDuration: Duration.zero,
      pageBuilder: (context, _, _) =>
          SocialPopupSequence(tokens: tokens, reduceMotion: reduceMotion),
    );
    return true;
  }
}

/// Instagram → YouTube → Telegram, ek time par ek card.
/// Artwork Rohit ki asal bheji photo hai; CTA / X / Maybe Later ke
/// tap-zone photo ke upar wahi jagah par hain jahan button bane hain.
class SocialPopupSequence extends StatefulWidget {
  const SocialPopupSequence({
    super.key,
    required this.tokens,
    this.reduceMotion = false,
  });

  final KadakTokens tokens;
  final bool reduceMotion;

  static const cards = <SocialCardSpec>[
    SocialCardSpec(
      name: 'Instagram',
      ctaLabel: 'Follow on Instagram',
      url: AppConfig.instagramUrl,
      artworkBase64: instagramArtworkBase64,
    ),
    SocialCardSpec(
      name: 'YouTube',
      ctaLabel: 'Subscribe on YouTube',
      url: AppConfig.youtubeUrl,
      artworkBase64: youtubeArtworkBase64,
    ),
    SocialCardSpec(
      name: 'Telegram',
      ctaLabel: 'Join on Telegram',
      url: AppConfig.telegramUrl,
      artworkBase64: telegramArtworkBase64,
    ),
  ];

  @override
  State<SocialPopupSequence> createState() => _SocialPopupSequenceState();
}

class _SocialPopupSequenceState extends State<SocialPopupSequence>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _flip;
  int _index = 0;
  bool _exiting = false;
  bool _busy = false;

  /// CTA khul gaya, user ke wapas aane par next card.
  bool _advanceOnResume = false;
  Timer? _resumeFallback;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _flip = AnimationController(
      vsync: this,
      duration: widget.reduceMotion
          ? const Duration(milliseconds: 140)
          : SocialFlipTransition.enterDuration,
    )..forward();
  }

  @override
  void dispose() {
    _resumeFallback?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _flip.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _advanceOnResume) {
      _advanceOnResume = false;
      _resumeFallback?.cancel();
      _advance();
    }
  }

  Future<void> _advance() async {
    if (_busy || !mounted) return;
    _busy = true;
    setState(() => _exiting = true);
    _flip.duration = widget.reduceMotion
        ? const Duration(milliseconds: 110)
        : SocialFlipTransition.exitDuration;
    _flip.reset();
    try {
      await _flip.forward().orCancel;
    } on TickerCanceled {
      return;
    }
    if (!mounted) return;
    if (_index >= SocialPopupSequence.cards.length - 1) {
      Navigator.of(context).pop();
      return;
    }
    setState(() {
      _index++;
      _exiting = false;
    });
    _flip.duration = widget.reduceMotion
        ? const Duration(milliseconds: 140)
        : SocialFlipTransition.enterDuration;
    _flip.reset();
    try {
      await _flip.forward().orCancel;
    } on TickerCanceled {
      return;
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _openCta() async {
    if (_busy || _advanceOnResume) return; // duplicate tap nahi
    final card = SocialPopupSequence.cards[_index];
    final opened = await SocialLinkLauncher.open(card.url);
    if (!mounted) return;
    if (!opened) {
      // Link na khule toh card wahin — user X/Maybe Later kar sakta hai.
      return;
    }
    _advanceOnResume = true;
    // Kuch phone par browser custom-tab mein app pause nahi hota;
    // tab bhi sequence atke nahi — 1.2s baad khud next card.
    _resumeFallback?.cancel();
    _resumeFallback = Timer(const Duration(milliseconds: 1200), () {
      if (!mounted || !_advanceOnResume) return;
      final state = WidgetsBinding.instance.lifecycleState;
      if (state == AppLifecycleState.resumed) {
        _advanceOnResume = false;
        _advance();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final card = SocialPopupSequence.cards[_index];
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _advance();
      },
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Dark blurred background cards ke beech bhi bana rehta hai.
          BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 7, sigmaY: 7),
            child: Container(color: Colors.black.withValues(alpha: 0.68)),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  // Artwork 1199x1312 — aspect kabhi bigde nahi, chhoti
                  // screen par height se width ghatega, clipping nahi.
                  const aspect = 1199 / 1312;
                  var width = math.min(constraints.maxWidth, 400.0);
                  if (width / aspect > constraints.maxHeight) {
                    width = constraints.maxHeight * aspect;
                  }
                  final height = width / aspect;
                  return Center(
                    child: AnimatedBuilder(
                      animation: _flip,
                      builder: (context, _) => SocialFlipTransition(
                        progress: _flip.value,
                        exiting: _exiting,
                        reduceMotion: widget.reduceMotion,
                        child: SizedBox(
                          width: width,
                          height: height,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(24),
                                child: Image.memory(
                                  card.artworkBytes,
                                  fit: BoxFit.cover,
                                  gaplessPlayback: true,
                                  errorBuilder: (_, _, _) => Container(
                                    color: const Color(0xFF111A12),
                                    alignment: Alignment.center,
                                    child: Text(
                                      card.ctaLabel,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              // X — photo ke top-right par.
                              _tapZone(
                                left: 0.84,
                                top: 0.015,
                                width: 0.145,
                                height: 0.085,
                                label: 'Band karo',
                                onTap: _advance,
                                cardWidth: width,
                                cardHeight: height,
                              ),
                              // CTA button — photo mein bana hua button.
                              _tapZone(
                                left: 0.10,
                                top: 0.665,
                                width: 0.80,
                                height: 0.135,
                                label: card.ctaLabel,
                                onTap: _openCta,
                                cardWidth: width,
                                cardHeight: height,
                              ),
                              // Maybe Later — photo ke neeche.
                              _tapZone(
                                left: 0.28,
                                top: 0.85,
                                width: 0.44,
                                height: 0.085,
                                label: 'Maybe Later',
                                onTap: _advance,
                                cardWidth: width,
                                cardHeight: height,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tapZone({
    required double left,
    required double top,
    required double width,
    required double height,
    required String label,
    required VoidCallback onTap,
    required double cardWidth,
    required double cardHeight,
  }) {
    return Positioned(
      left: left * cardWidth,
      top: top * cardHeight,
      width: width * cardWidth,
      height: math.max(height * cardHeight, 44),
      child: Semantics(
        button: true,
        label: label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: const SizedBox.expand(),
        ),
      ),
    );
  }
}
