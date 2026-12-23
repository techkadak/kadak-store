import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/configuration/app_config.dart';
import '../../design_system/tokens/kadak_tokens.dart';
import '../onboarding/onboarding_screens.dart' show KadakLogo;

/// Popup ke 6 reference variants.
enum PopupVariant {
  neonGlass,
  liquidGlass,
  anime,
  pixelRetro,
  minimalIos,
  cyberpunk,
}

/// Theme → popup design mapping. Manual theme hi design tay karta hai.
abstract final class PopupThemeRegistry {
  static PopupVariant variantFor(KadakTokens t) => switch (t.id) {
    'liquid-glass-blue' ||
    'glassmorphism' ||
    'liquid-glass' => PopupVariant.liquidGlass,
    'retro-pixel-sunset' ||
    'pixel-art' ||
    'retro-arcade' => PopupVariant.pixelRetro,
    'ninja-orange' || 'pirate-blue' || 'titan-red' => PopupVariant.anime,
    'minimal-store' ||
    'pure-light' ||
    'material-you' => PopupVariant.minimalIos,
    'rainbow-neon' ||
    'cursed-purple' ||
    'cyberpunk-hud' => PopupVariant.cyberpunk,
    _ => PopupVariant.neonGlass,
  };
}

/// Har fresh launch par ek baar — session mein dobara nahi,
/// dismissal kabhi permanent save nahi hota.
abstract final class FollowLikePopupController {
  static bool _shownThisSession = false;

  @visibleForTesting
  static void resetForTest() => _shownThisSession = false;

  static bool get shownThisSession => _shownThisSession;

  /// Popup dikhaya toh true. Pehle se dikha ho toh kuch nahi karta.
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
      barrierLabel: 'Follow Tech Kadak',
      barrierColor: Colors.transparent,
      transitionDuration: Duration.zero,
      pageBuilder: (context, _, _) =>
          FollowLikePopup(tokens: tokens, reduceMotion: reduceMotion),
    );
    return true;
  }
}

/// 3D flip animation — andar 650ms rotateY -90°→0 scale .85→1,
/// bahar 400ms ulta. Reduced motion mein sirf halka fade.
class PopupFlipAnimation extends StatelessWidget {
  const PopupFlipAnimation({
    super.key,
    required this.progress,
    required this.reduceMotion,
    required this.child,
  });

  /// 0 = band, 1 = poora khula.
  final double progress;
  final bool reduceMotion;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = progress.clamp(0.0, 1.0);
    if (reduceMotion) return Opacity(opacity: t, child: child);
    final matrix = Matrix4.identity()
      ..setEntry(3, 2, 0.0012)
      ..rotateY(-math.pi / 2 * (1 - t));
    return Opacity(
      opacity: t,
      child: Transform(
        alignment: Alignment.center,
        transform: matrix,
        child: Transform.scale(scale: 0.85 + 0.15 * t, child: child),
      ),
    );
  }
}

/// Zip patch se liya gaya achha hissa: sirf https social link khulega,
/// khaali/galat/dusri scheme wala URL chup-chaap ignore hoga.
bool isSafeSocialUrl(String value) {
  final uri = Uri.tryParse(value.trim());
  return uri != null && uri.scheme == 'https' && uri.host.isNotEmpty;
}

Future<bool> openSocialUrl(String value) async {
  if (!isSafeSocialUrl(value)) return false;
  try {
    return await launchUrl(
      Uri.parse(value.trim()),
      mode: LaunchMode.externalApplication,
    );
  } catch (_) {
    // Link na khule toh popup wahin rehta hai, crash nahi.
    return false;
  }
}

class SocialMediaActionButton extends StatefulWidget {
  const SocialMediaActionButton({
    super.key,
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.url,
    required this.tokens,
    required this.light,
    this.onOpened,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final String url;
  final KadakTokens tokens;
  final bool light;
  final VoidCallback? onOpened;

  @override
  State<SocialMediaActionButton> createState() =>
      _SocialMediaActionButtonState();
}

class _SocialMediaActionButtonState extends State<SocialMediaActionButton> {
  bool _opening = false;

  Future<void> _open() async {
    if (_opening) return; // double-tap se do baar link nahi khulega
    setState(() => _opening = true);
    widget.onOpened?.call();
    await openSocialUrl(widget.url);
    if (mounted) setState(() => _opening = false);
  }

  @override
  Widget build(BuildContext context) {
    final label = widget.label;
    final light = widget.light;
    final tokens = widget.tokens;
    final icon = widget.icon;
    final iconColor = widget.iconColor;
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: _open,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
            decoration: BoxDecoration(
              color: light
                  ? Colors.white.withValues(alpha: 0.75)
                  : Colors.white.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: light
                    ? const Color(0xFFE2E6F0)
                    : tokens.accent.withValues(alpha: 0.55),
                width: 1.2,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 28, color: iconColor),
                const SizedBox(height: 7),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  style: TextStyle(
                    fontSize: 11.5,
                    height: 1.15,
                    fontWeight: FontWeight.w700,
                    color: light ? const Color(0xFF1B2233) : Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Follow & Like popup — reference design, theme variant ke saath.
class FollowLikePopup extends StatefulWidget {
  const FollowLikePopup({
    super.key,
    required this.tokens,
    this.reduceMotion = false,
  });

  final KadakTokens tokens;
  final bool reduceMotion;

  @override
  State<FollowLikePopup> createState() => _FollowLikePopupState();
}

class _FollowLikePopupState extends State<FollowLikePopup>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _closing = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.reduceMotion
          ? const Duration(milliseconds: 120)
          : const Duration(milliseconds: 650),
      reverseDuration: widget.reduceMotion
          ? const Duration(milliseconds: 100)
          : const Duration(milliseconds: 400),
    )..forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _close() async {
    if (_closing) return;
    setState(() => _closing = true);
    await _controller.reverse();
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = widget.tokens;
    final variant = PopupThemeRegistry.variantFor(tokens);
    final light = variant == PopupVariant.minimalIos;
    final curved = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    // Back button bhi flip-out se band karega, achanak gayab nahi hoga
    // (zip patch ka PopScope wala idea, band karne ki azaadi ke saath).
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _close();
      },
      child: AnimatedBuilder(
        animation: curved,
        builder: (context, _) {
          final t = curved.value;
          return Stack(
            fit: StackFit.expand,
            children: [
              // Stage 1 — dark backdrop + halka blur, fade ke saath.
              Opacity(
                opacity: t,
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
                  child: Container(color: Colors.black.withValues(alpha: 0.62)),
                ),
              ),
              Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 28,
                  ),
                  child: AbsorbPointer(
                    absorbing: _closing,
                    child: PopupFlipAnimation(
                      progress: t,
                      reduceMotion: widget.reduceMotion,
                      child: _card(context, variant, light, t),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _card(
    BuildContext context,
    PopupVariant variant,
    bool light,
    double t,
  ) {
    final tokens = widget.tokens;
    final radius = switch (variant) {
      PopupVariant.pixelRetro => 12.0,
      PopupVariant.cyberpunk => 18.0,
      PopupVariant.minimalIos => 30.0,
      _ => 26.0,
    };
    final heading = switch (variant) {
      PopupVariant.liquidGlass => 'Stay Connected!',
      PopupVariant.anime => 'Join\nTech Kadak Family!',
      PopupVariant.minimalIos => 'Follow & Like\nTech Kadak',
      PopupVariant.pixelRetro => 'SUPPORT\nTECH KADAK!',
      PopupVariant.cyberpunk => 'SUPPORT\nTECH KADAK',
      PopupVariant.neonGlass => 'Support\nTech Kadak!',
    };
    final fg = light ? const Color(0xFF141A2A) : Colors.white;
    final sub = light
        ? const Color(0xFF5A6478)
        : Colors.white.withValues(alpha: 0.78);

    Widget staggered(int i, Widget child) {
      final start = 0.55 + i * 0.12;
      final local = ((t - start) / 0.35).clamp(0.0, 1.0);
      return Opacity(
        opacity: widget.reduceMotion ? 1 : local,
        child: Transform.translate(
          offset: Offset(0, widget.reduceMotion ? 0 : 10 * (1 - local)),
          child: child,
        ),
      );
    }

    return Container(
      constraints: const BoxConstraints(maxWidth: 400),
      decoration: BoxDecoration(
        gradient: light
            ? const LinearGradient(
                colors: [Color(0xFFFFFFFF), Color(0xFFEAF0FA)],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              )
            : LinearGradient(
                colors: [
                  tokens.backgroundElevated,
                  tokens.surface,
                  tokens.background,
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: light ? const Color(0xFFDCE3F2) : tokens.accent,
          width: variant == PopupVariant.pixelRetro ? 2.4 : 1.6,
        ),
        boxShadow: [
          BoxShadow(
            color: (light ? Colors.black : tokens.accent).withValues(
              alpha: light ? 0.22 : 0.45,
            ),
            blurRadius: 34,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          if (!light)
            Positioned(
              right: -18,
              top: 34,
              child: Opacity(
                opacity: 0.9,
                child: Image.asset(
                  KadakAssetsHero.forVariant(variant),
                  width: 132,
                  height: 132,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 20, 22, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const KadakLogo(size: 38),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'KADAK STORE',
                        style: TextStyle(
                          fontFamily: variant == PopupVariant.pixelRetro
                              ? 'monospace'
                              : tokens.headingFontFamily,
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.6,
                          color: fg,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Band karo',
                      onPressed: _close,
                      icon: Icon(Icons.close, color: fg),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Padding(
                  padding: EdgeInsets.only(right: light ? 0 : 96),
                  child: Text(
                    heading,
                    style: TextStyle(
                      fontFamily: variant == PopupVariant.pixelRetro
                          ? 'monospace'
                          : tokens.headingFontFamily,
                      fontSize: 29,
                      height: 1.08,
                      fontWeight: FontWeight.w900,
                      color: fg,
                      shadows: variant == PopupVariant.cyberpunk
                          ? [
                              Shadow(
                                color: tokens.accent.withValues(alpha: 0.8),
                                blurRadius: 16,
                              ),
                            ]
                          : null,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Padding(
                  padding: EdgeInsets.only(right: light ? 0 : 96),
                  child: Text(
                    'Follow & Like to get latest apps, updates, themes '
                    'and exclusive content.',
                    style: TextStyle(fontSize: 13.5, height: 1.35, color: sub),
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: staggered(
                        0,
                        SocialMediaActionButton(
                          icon: Icons.play_circle_fill,
                          iconColor: const Color(0xFFFF0033),
                          label: 'Subscribe on YouTube',
                          url: AppConfig.youtubeUrl,
                          tokens: tokens,
                          light: light,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: staggered(
                        1,
                        SocialMediaActionButton(
                          icon: Icons.camera_alt,
                          iconColor: const Color(0xFFE1306C),
                          label: 'Follow on Instagram',
                          url: AppConfig.instagramUrl,
                          tokens: tokens,
                          light: light,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: staggered(
                        2,
                        SocialMediaActionButton(
                          icon: Icons.send,
                          iconColor: const Color(0xFF2AABEE),
                          label: 'Join Telegram',
                          url: AppConfig.telegramUrl,
                          tokens: tokens,
                          light: light,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                staggered(
                  3,
                  FilledButton(
                    onPressed: () => openSocialUrl(AppConfig.instagramUrl),
                    style: FilledButton.styleFrom(
                      backgroundColor: light
                          ? const Color(0xFF2F7BFF)
                          : tokens.accent,
                      foregroundColor: light ? Colors.white : tokens.onAccent,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(
                          variant == PopupVariant.pixelRetro ? 10 : 999,
                        ),
                      ),
                      textStyle: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    child: const Text('Follow & Like Now  →'),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.card_giftcard,
                      size: 17,
                      color: light ? const Color(0xFF2F7BFF) : tokens.accent,
                    ),
                    const SizedBox(width: 7),
                    Flexible(
                      child: Text(
                        'Get Early Access to New Apps',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: sub,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                TextButton(
                  onPressed: _close,
                  child: Text(
                    'Maybe Later',
                    style: TextStyle(color: sub, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Variant hisaab original mascot art — copyrighted character nahi.
abstract final class KadakAssetsHero {
  static String forVariant(PopupVariant v) => switch (v) {
    PopupVariant.anime => 'assets/characters/char-2.webp',
    PopupVariant.pixelRetro => 'assets/characters/char-4.webp',
    PopupVariant.cyberpunk => 'assets/characters/char-3.webp',
    PopupVariant.liquidGlass => 'assets/artwork/liquid-glass.webp',
    _ => 'assets/artwork/hero.webp',
  };
}
