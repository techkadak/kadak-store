import 'package:flutter/material.dart';

/// Background par theme ki pehchan — scanline, paper, grid, glow wagera.
/// Sab static painter se banta hai, animation/blur ka kharcha nahi.
enum KadakBackgroundEffect {
  none,
  crtScanlines,
  glassGlow,
  liquidAurora,
  cinematic,
  pixelGrid,
  paper,
  rainbow,
  minimal,
  hudGrid,
  dynamicBlobs,
  dotted,
  sparkle,
  doodle,
  folderTabs,
  // v5.8 photo themes — har ek ka apna background painter.
  avatarBubbles,
  sunnyRays,
  neonHalo,
  auroraGlass,
  zenithCalm,
  brutalShapes,
}

/// Bottom navigation ki shakal har theme mein alag.
enum KadakNavStyle {
  pill,
  arcade,
  glass,
  liquid,
  cinematic,
  pixel,
  sketch,
  rainbow,
  minimal,
  hud,
  material,
  avatar,
  sunny,
  neon,
  frosted,
  zenith,
  brutal,
}

/// Card/button/dialog ki shape language.
enum KadakShapeStyle {
  rounded,
  arcade,
  glass,
  liquid,
  cinematic,
  pixel,
  sketch,
  editorial,
  hud,
  material,
  avatar,
  sunny,
  neon,
  frosted,
  zenith,
  brutal,
}

/// Ek theme ki poori UI identity — sirf rang nahi: typography feel,
/// shape, nav, background effect, shadow aur animation curve bhi.
/// Widgets sirf yahi tokens use karte hain, hardcoded style nahi.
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
    this.description = '',
    this.completeUi = false,
    this.backgroundEffect = KadakBackgroundEffect.none,
    this.navStyle = KadakNavStyle.pill,
    this.shapeStyle = KadakShapeStyle.rounded,
    this.cardRadius = KadakSpacing.cardRadius,
    this.buttonRadius = 999,
    this.navRadius = 28,
    this.borderWidth = 1,
    this.surfaceAlpha = 1,
    this.glowAlpha = 0.14,
    this.hardShadow = false,
    this.gradientButton = false,
    this.headingFontFamily,
    this.bodyFontFamily,
    this.headingLetterSpacing = 0,
    this.headingWeight = FontWeight.w800,
    this.heroHeight = 238,
    this.animationDuration = const Duration(milliseconds: 250),
    this.animationCurve = Curves.easeOutCubic,
    this.gradientColors = const [],
  });

  final String id;
  final String name;
  final String description;

  /// True = 10 complete-UI themes (poori identity badalti hai).
  final bool completeUi;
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

  final KadakBackgroundEffect backgroundEffect;
  final KadakNavStyle navStyle;
  final KadakShapeStyle shapeStyle;
  final double cardRadius;
  final double buttonRadius;
  final double navRadius;
  final double borderWidth;

  /// Glass themes mein surface translucent hota hai.
  final double surfaceAlpha;
  final double glowAlpha;

  /// Pixel/sketch/arcade mein offset hard shadow, blur wala nahi.
  final bool hardShadow;
  final bool gradientButton;

  /// Theme ki apni typography — null ho toh user ki font choice chalti hai.
  final String? headingFontFamily;
  final String? bodyFontFamily;
  final double headingLetterSpacing;
  final FontWeight headingWeight;
  final double heroHeight;
  final Duration animationDuration;
  final Curve animationCurve;
  final List<Color> gradientColors;

  bool get isLight => brightness == Brightness.light;
  String get brightnessLabel => isLight ? 'Light' : 'Dark';

  Color get cardColor => surface.withValues(alpha: surfaceAlpha);
  Color get raisedColor => surfaceRaised.withValues(alpha: surfaceAlpha);

  List<Color> get accentGradient =>
      gradientColors.isNotEmpty ? gradientColors : [accent, accentSecondary];

  BorderRadius get cardBorderRadius => BorderRadius.circular(cardRadius);
  BorderRadius get buttonBorderRadius => BorderRadius.circular(buttonRadius);

  /// Theme hisaab ki parchaai — hard offset ya soft glow.
  List<BoxShadow> shadow({bool strong = false}) {
    if (hardShadow) {
      return [
        BoxShadow(
          color: border,
          offset: Offset(strong ? 5 : 3, strong ? 5 : 3),
        ),
      ];
    }
    return [
      BoxShadow(
        color: accent.withValues(alpha: strong ? glowAlpha * 2 : glowAlpha),
        blurRadius: strong ? 24 : 16,
      ),
    ];
  }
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

/// 5 downloading animation styles — 3D feel, asal progress ke saath.
enum KadakDownloadStyle {
  cube3d('3D Cube', 'Ghoomta hua 3D cube, progress se bharta hai'),
  orbitRing('Orbit Ring', 'Gole ke chaaron or ghoomta grah'),
  liquidWave('Liquid Wave', 'Sheeshe ke gole mein leher bharti hai'),
  rocket('Rocket', 'Progress ke saath rocket upar udta hai'),
  blockStack('Block Stack', 'Blocks ek-ek karke judte hain');

  const KadakDownloadStyle(this.label, this.description);
  final String label;
  final String description;

  static KadakDownloadStyle byId(String? id) => values.firstWhere(
    (v) => v.name == id,
    orElse: () => KadakDownloadStyle.cube3d,
  );
}

/// 6 navigation bar variants (reference sheet hisaab) + theme default.
enum KadakNavChoice {
  themeDefault('Theme Default', 'Jo theme chuna, waisa nav'),
  neonGlass('Neon Glass', 'Default Tech Kadak neon pill'),
  liquidGlass('Liquid Glass', 'Modern fluid sheesha'),
  anime('Anime Style', 'Character theme cloud icons'),
  pixelRetro('Pixel Retro', '8-bit gaming chaukor bar'),
  minimalIos('Minimal iOS', 'Clean safed elegant bar'),
  cyberpunk('Cyberpunk', 'Futuristic neon HUD bar');

  const KadakNavChoice(this.label, this.description);
  final String label;
  final String description;

  static KadakNavChoice byId(String? id) => switch (id) {
    // Purane saved choices naye variants par map — setting toote nahi.
    'floatingPill' => KadakNavChoice.neonGlass,
    'glassDock' => KadakNavChoice.liquidGlass,
    'brutalBlock' => KadakNavChoice.pixelRetro,
    'centerCircle' => KadakNavChoice.anime,
    'fullBar' => KadakNavChoice.minimalIos,
    _ => values.firstWhere(
      (v) => v.name == id,
      orElse: () => KadakNavChoice.themeDefault,
    ),
  };
}

/// 20 card animation styles — 10 reference videos se + 10 effects library se.
enum KadakCardAnimationStyle {
  stackSwipe('Stack Swipe', 'Card stack side se ghumta hua'),
  walletFan('Wallet Fan', 'Cards pankhe ki tarah khulte hain'),
  scatterGrid('Scatter Grid', 'Bikhre cards grid mein jamte hain'),
  diagonalCascade('Diagonal Cascade', 'Tedhi 3D cascade entry'),
  flip3d('3D Flip', 'Page ki tarah 3D flip'),
  cubeRotate('Cube Rotate', 'Cube ghoom kar card banta hai'),
  neonTrace('Neon Trace', 'Kinare par neon roshni daudti hai'),
  orbitSparkle('Orbit Sparkle', 'Chamak card ke chaaron or'),
  morphExpand('Morph Expand', 'Chhota icon phool kar card'),
  tiltPress('3D Tilt', 'Dabane par 3D jhukav'),
  slideUp('Slide Up', 'Neeche se upar sarakta card'),
  slideDown('Slide Down', 'Upar se neeche aata card'),
  zoomIn('Zoom In', 'Chhote se bada hota card'),
  bounceDrop('Bounce Drop', 'Uchhal kar girta card'),
  swingIn('Swing In', 'Jhoolte hue aata card'),
  spiralIn('Spiral In', 'Ghoomte hue beech mein jamta card'),
  waveIn('Wave In', 'Leher ki tarah aata card'),
  glitchIn('Glitch In', 'Halki glitch ke saath card'),
  curtainOpen('Curtain Open', 'Parda khulne jaisa card'),
  heartbeat('Heartbeat', 'Dhadkan jaisa pulse card');

  const KadakCardAnimationStyle(this.label, this.description);
  final String label;
  final String description;

  static KadakCardAnimationStyle byId(String? id) => values.firstWhere(
    (v) => v.name == id,
    orElse: () => KadakCardAnimationStyle.stackSwipe,
  );
}

/// 12 headline styles — section headings par lagte hain, kuch chalte hue.
enum KadakHeadlineStyle {
  bold('Bold', 'Mota saaf headline'),
  serif('Serif', 'Kitab wala serif headline'),
  neonGlow('Neon Glow', 'Chamakta hua neon headline'),
  outline('Outline', 'Khokhla outline headline'),
  marker('Marker', 'Peeche marker highlight'),
  marquee('Chalti Headline', 'Headline chalti rehti hai'),
  waveLetters('Wave Letters', 'Akshar leher mein uchhalte hain'),
  gradientShift('Gradient Shift', 'Rang badalta gradient headline'),
  typewriter('Typewriter', 'Ek-ek akshar type hota hai'),
  bounceLetters('Bounce Letters', 'Akshar uchhal kar aate hain'),
  glowPulse('Glow Pulse', 'Dhadakti neon chamak'),
  underlineDraw('Underline Draw', 'Neeche line khinchti hai');

  const KadakHeadlineStyle(this.label, this.description);
  final String label;
  final String description;

  static KadakHeadlineStyle byId(String? id) => values.firstWhere(
    (v) => v.name == id,
    orElse: () => KadakHeadlineStyle.bold,
  );
}
