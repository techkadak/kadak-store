import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/configuration/app_config.dart';
import '../../core/animations/animations.dart';
import '../../design_system/tokens/kadak_tokens.dart';
import '../../shared/providers/app_providers.dart';
import '../../shared/widgets/buttons/kadak_buttons.dart';
import '../../shared/widgets/cards/kadak_cards.dart';

/// Kadak Store logo — Rohit ka bheja hua asal logo har jagah
/// (header, splash, welcome, auth). Asset na mile toh K fallback.
class KadakLogo extends StatelessWidget {
  const KadakLogo({super.key, this.size = 46});
  final double size;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.26),
      child: Image.asset(
        KadakAssets.logo,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: const Color(0xFF0B1408),
            borderRadius: BorderRadius.circular(size * 0.26),
            border: Border.all(color: const Color(0xFFB6FF00), width: 1.6),
          ),
          child: Text(
            'K',
            style: TextStyle(
              color: const Color(0xFFB6FF00),
              fontSize: size * 0.58,
              fontWeight: FontWeight.w900,
              fontStyle: FontStyle.italic,
            ),
          ),
        ),
      ),
    );
  }
}

class _ParticlesPainter extends CustomPainter {
  _ParticlesPainter(this.progress, this.color);
  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color.withValues(alpha: 0.5 * progress);
    final random = math.Random(42);
    for (var i = 0; i < 42; i++) {
      final x = random.nextDouble() * size.width;
      final y =
          (random.nextDouble() * size.height -
              progress * 26 * (0.4 + random.nextDouble())) %
          size.height;
      canvas.drawCircle(
        Offset(x, y < 0 ? y + size.height : y),
        1 + random.nextDouble() * 1.8,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_ParticlesPainter old) => old.progress != progress;
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.progress, this.color);
  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Offset.zero & size,
      -math.pi / 2,
      math.pi * 2 * progress,
      false,
      paint,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.progress != progress;
}

/// Cinematic splash — 3500ms master timeline, exact overlap/boundary.
/// Network ka wait nahi; timeline khatam hote hi aage.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  MasterTimeline? _timeline;
  bool _navigated = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_timeline != null) return;
    final settings = ref.read(settingsProvider);
    final motion = MotionPreferences.of(
      context,
      userReduceMotion: settings.reduceMotion,
      userIntensity: settings.animationIntensity,
    );
    _timeline = MasterTimeline.splash(this, reducedMotion: motion.reduceMotion);
    _timeline!.play().then((_) => _goNext());
  }

  Future<void> _goNext() async {
    if (_navigated || !mounted) return;
    _navigated = true;
    final prefs = await ref.read(preferencesProvider.future);
    if (!mounted) return;
    if (prefs.onboardingDone) {
      context.go('/apps');
    } else {
      context.go('/welcome');
    }
  }

  @override
  void dispose() {
    _timeline?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ref.watch(themeProvider);
    final timeline = _timeline;
    if (timeline == null) {
      return Scaffold(backgroundColor: Colors.black, body: const SizedBox());
    }
    return Scaffold(
      backgroundColor: Colors.black,
      body: AnimatedBuilder(
        animation: timeline,
        builder: (context, _) {
          final glow = timeline.valueFor('glow');
          final particles = timeline.valueFor('particles');
          final logo = timeline.valueFor('logo');
          final ring = timeline.valueFor('ring');
          final mascot = timeline.valueFor('mascot');
          final title = timeline.valueFor('title');
          final subtitle = timeline.valueFor('subtitle');
          final loader = timeline.valueFor('loader');
          final transition = timeline.valueFor('transition');
          return Opacity(
            opacity: 1 - transition * 0.25,
            child: Stack(
              fit: StackFit.expand,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: Alignment.center,
                      radius: 1.1,
                      colors: [
                        tokens.accentSecondary.withValues(alpha: 0.34 * glow),
                        tokens.accent.withValues(alpha: 0.16 * glow),
                        Colors.black,
                      ],
                    ),
                  ),
                ),
                Opacity(
                  opacity: 0.32 * glow,
                  child: Image.asset(
                    KadakAssets.animeBackground,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const SizedBox.shrink(),
                  ),
                ),
                CustomPaint(
                  painter: _ParticlesPainter(particles, tokens.accent),
                ),
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 168,
                        height: 168,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            CustomPaint(
                              size: const Size(168, 168),
                              painter: _RingPainter(ring, tokens.accent),
                            ),
                            Opacity(
                              opacity: logo,
                              child: Transform.scale(
                                scale: 0.65 + 0.35 * logo,
                                child: const KadakLogo(size: 104),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      Opacity(
                        opacity: mascot,
                        child: Transform.translate(
                          offset: Offset(0, 14 * (1 - mascot)),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(18),
                            child: Image.asset(
                              KadakAssets.updateRobot,
                              width: 56,
                              height: 56,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => Icon(
                                Icons.workspace_premium,
                                size: 34,
                                color: tokens.warning,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Opacity(
                        opacity: title,
                        child: Transform.translate(
                          offset: Offset(0, 16 * (1 - title)),
                          child: const Text(
                            'KADAK STORE',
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
                        opacity: subtitle,
                        child: Text(
                          'Discover. Download. Stay Updated.',
                          style: TextStyle(
                            color: tokens.textSecondary,
                            fontSize: 15,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Positioned(
                  left: 72,
                  right: 72,
                  bottom: 64,
                  child: Opacity(
                    opacity: loader,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: loader,
                        minHeight: 4,
                        backgroundColor: tokens.surfaceRaised,
                        color: tokens.accent,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Welcome screen — 1600ms timeline, GET STARTED / SKIP INTRO.
class WelcomeScreen extends ConsumerStatefulWidget {
  const WelcomeScreen({super.key});

  @override
  ConsumerState<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends ConsumerState<WelcomeScreen>
    with SingleTickerProviderStateMixin {
  MasterTimeline? _timeline;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_timeline != null) return;
    final settings = ref.read(settingsProvider);
    final motion = MotionPreferences.of(
      context,
      userReduceMotion: settings.reduceMotion,
      userIntensity: settings.animationIntensity,
    );
    _timeline = MasterTimeline.welcome(this, reducedMotion: motion.reduceMotion)
      ..play();
  }

  @override
  void dispose() {
    _timeline?.dispose();
    super.dispose();
  }

  Future<void> _skip() async {
    final prefs = await ref.read(preferencesProvider.future);
    await prefs.setOnboardingDone(true);
    if (mounted) context.go('/auth');
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ref.watch(themeProvider);
    final timeline = _timeline;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(KadakSpacing.screenInset),
          child: timeline == null
              ? const SizedBox()
              : AnimatedBuilder(
                  animation: timeline,
                  builder: (context, _) {
                    Widget fade(String id, Widget child) => Opacity(
                      opacity: timeline.valueFor(id),
                      child: Transform.translate(
                        offset: Offset(0, 18 * (1 - timeline.valueFor(id))),
                        child: child,
                      ),
                    );
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Spacer(),
                        fade(
                          'mascot',
                          Center(
                            child: Stack(
                              alignment: Alignment.bottomRight,
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(28),
                                  child: Image.asset(
                                    KadakAssets.character(1),
                                    width: 168,
                                    height: 210,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) =>
                                        const KadakLogo(size: 116),
                                  ),
                                ),
                                const KadakLogo(size: 64),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 30),
                        fade(
                          'heading',
                          Text(
                            'WELCOME TO\nKADAK STORE',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.displaySmall
                                ?.copyWith(fontWeight: FontWeight.w900),
                          ),
                        ),
                        const SizedBox(height: 14),
                        fade(
                          'description',
                          Text(
                            'Your destination for amazing open-source Android apps.',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodyLarge,
                          ),
                        ),
                        const Spacer(),
                        fade(
                          'button',
                          PrimaryButton(
                            label: 'GET STARTED',
                            tokens: tokens,
                            onPressed: () => context.go('/tour'),
                          ),
                        ),
                        const SizedBox(height: 12),
                        SecondaryButton(
                          label: 'SKIP INTRO',
                          tokens: tokens,
                          onPressed: _skip,
                        ),
                        const SizedBox(height: 10),
                      ],
                    );
                  },
                ),
        ),
      ),
    );
  }
}

class _TourPage {
  const _TourPage(this.icon, this.heading, this.description, this.image);
  final IconData icon;
  final String image;
  final String heading;
  final String description;
}

const _tourPages = [
  _TourPage(
    Icons.explore,
    'Discover Amazing Apps',
    'Roz naye open-source Android apps explore karo, asal catalog se.',
    'assets/characters/char-1.webp',
  ),
  _TourPage(
    Icons.new_releases,
    'Fresh Apps Every Day',
    'Daily Updates mein naye apps, NEW badge aur latest releases.',
    'assets/characters/char-4.webp',
  ),
  _TourPage(
    Icons.leaderboard,
    "Find What's Trending",
    'Top Apps, rankings aur category leaderboards — asal signals se.',
    'assets/characters/char-2.webp',
  ),
  _TourPage(
    Icons.download,
    'Download Apps Inside Kadak Store',
    'APK yahin download hoga, asal progress ke saath. Update bhi yahin.',
    'assets/characters/char-3.webp',
  ),
  _TourPage(
    Icons.palette,
    'Make It Yours',
    '9 themes, fonts aur navigation styles — apne hisaab se sajao.',
    'assets/characters/char-5.webp',
  ),
];

/// 5-step interactive tour — Next/Back/Skip/dots/swipe/Finish, persist.
class TourScreen extends ConsumerStatefulWidget {
  const TourScreen({super.key});

  @override
  ConsumerState<TourScreen> createState() => _TourScreenState();
}

class _TourScreenState extends ConsumerState<TourScreen> {
  final _controller = PageController();
  int _page = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    final prefs = await ref.read(preferencesProvider.future);
    await prefs.setOnboardingDone(true);
    if (!mounted) return;
    if (prefs.socialSeen) {
      context.go('/auth');
    } else {
      context.go('/social');
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ref.watch(themeProvider);
    final text = Theme.of(context).textTheme;
    final last = _page == _tourPages.length - 1;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(KadakSpacing.screenInset),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: _finish,
                  child: const Text('Skip'),
                ),
              ),
              Expanded(
                child: PageView.builder(
                  controller: _controller,
                  itemCount: _tourPages.length,
                  onPageChanged: (i) => setState(() => _page = i),
                  itemBuilder: (context, i) {
                    final page = _tourPages[i];
                    return Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Stack(
                          alignment: Alignment.bottomRight,
                          children: [
                            Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(30),
                                boxShadow: [
                                  BoxShadow(
                                    color: tokens.accent.withValues(
                                      alpha: 0.35,
                                    ),
                                    blurRadius: 34,
                                  ),
                                ],
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(30),
                                child: Image.asset(
                                  page.image,
                                  width: 190,
                                  height: 238,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => Container(
                                    width: 190,
                                    height: 238,
                                    color: tokens.surface,
                                    child: Icon(
                                      page.icon,
                                      size: 68,
                                      color: tokens.accent,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: LinearGradient(
                                  colors: [
                                    tokens.accent,
                                    tokens.accentSecondary,
                                  ],
                                ),
                              ),
                              child: Icon(
                                page.icon,
                                size: 26,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 34),
                        Text(
                          page.heading,
                          textAlign: TextAlign.center,
                          style: text.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          page.description,
                          textAlign: TextAlign.center,
                          style: text.bodyLarge,
                        ),
                      ],
                    );
                  },
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < _tourPages.length; i++)
                    AnimatedContainer(
                      duration: AnimationConfig.pageIndicator,
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: i == _page ? 26 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: i == _page ? tokens.accent : tokens.border,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 26),
              Row(
                children: [
                  if (_page > 0)
                    Expanded(
                      child: SecondaryButton(
                        label: 'Back',
                        tokens: tokens,
                        onPressed: () => _controller.previousPage(
                          duration: AnimationConfig.pageTransition,
                          curve: AnimationConfig.transitionCurve,
                        ),
                      ),
                    ),
                  if (_page > 0) const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: PrimaryButton(
                      label: last ? 'Finish' : 'Next',
                      tokens: tokens,
                      onPressed: last
                          ? _finish
                          : () => _controller.nextPage(
                              duration: AnimationConfig.pageTransition,
                              curve: AnimationConfig.transitionCurve,
                            ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Social community screen — asal URLs, skip turant, baar-baar nahi.
class SocialScreen extends ConsumerStatefulWidget {
  const SocialScreen({super.key, this.fromSettings = false});
  final bool fromSettings;

  @override
  ConsumerState<SocialScreen> createState() => _SocialScreenState();
}

class _SocialScreenState extends ConsumerState<SocialScreen>
    with SingleTickerProviderStateMixin {
  MasterTimeline? _timeline;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_timeline != null) return;
    final settings = ref.read(settingsProvider);
    final motion = MotionPreferences.of(
      context,
      userReduceMotion: settings.reduceMotion,
      userIntensity: settings.animationIntensity,
    );
    _timeline = MasterTimeline.social(this, reducedMotion: motion.reduceMotion)
      ..play();
  }

  @override
  void dispose() {
    _timeline?.dispose();
    super.dispose();
  }

  Future<void> _continue() async {
    final prefs = await ref.read(preferencesProvider.future);
    await prefs.setSocialSeen(true);
    if (!mounted) return;
    if (widget.fromSettings) {
      context.pop();
    } else {
      context.go('/auth');
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ref.watch(themeProvider);
    final text = Theme.of(context).textTheme;
    final timeline = _timeline;
    Widget fade(String id, Widget child) {
      if (timeline == null) return child;
      return AnimatedBuilder(
        animation: timeline,
        builder: (context, _) => Opacity(
          opacity: timeline.valueFor(id),
          child: Transform.translate(
            offset: Offset(0, 20 * (1 - timeline.valueFor(id))),
            child: child,
          ),
        ),
      );
    }

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(KadakSpacing.screenInset),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(),
              Text(
                'JOIN THE TECH KADAK\nCOMMUNITY',
                textAlign: TextAlign.center,
                style: text.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 28),
              fade(
                'instagram',
                GlassCard(
                  tokens: tokens,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: Image.asset(
                          KadakAssets.followInstagram,
                          height: 110,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const SizedBox.shrink(),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Icon(
                            Icons.camera_alt,
                            color: tokens.accent,
                            size: 30,
                          ),
                          const SizedBox(width: 12),
                          Text(
                            '@techkadak',
                            style: text.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Daily Free Apps • Tech Tricks • Setup Guides',
                        style: text.bodyMedium,
                      ),
                      const SizedBox(height: 16),
                      PrimaryButton(
                        label: 'Follow Now',
                        tokens: tokens,
                        onPressed: () => launchUrl(
                          Uri.parse(AppConfig.instagramUrl),
                          mode: LaunchMode.externalApplication,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              fade(
                'youtube',
                GlassCard(
                  tokens: tokens,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: Image.asset(
                          KadakAssets.subscribeYoutube,
                          height: 110,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const SizedBox.shrink(),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          const Icon(
                            Icons.play_circle_fill,
                            color: Color(0xFFFF0000),
                            size: 32,
                          ),
                          const SizedBox(width: 12),
                          Text(
                            '@techkadak',
                            style: text.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Free Apps • Tech Tricks • App Reviews',
                        style: text.bodyMedium,
                      ),
                      const SizedBox(height: 16),
                      PrimaryButton(
                        label: 'Subscribe Now',
                        tokens: tokens,
                        onPressed: () => launchUrl(
                          Uri.parse(AppConfig.youtubeUrl),
                          mode: LaunchMode.externalApplication,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const Spacer(),
              SecondaryButton(
                label: 'Skip, Kadak Store kholo',
                tokens: tokens,
                onPressed: _continue,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
