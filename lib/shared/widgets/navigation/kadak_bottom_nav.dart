import 'dart:ui';

import 'package:flutter/material.dart';

import '../../../design_system/tokens/kadak_tokens.dart';

class KadakNavItem {
  const KadakNavItem(this.icon, this.selectedIcon, this.label);
  final IconData icon;
  final IconData selectedIcon;
  final String label;
}

/// Bottom navigation — 6 reference variants (Neon Glass, Liquid Glass,
/// Anime, Pixel Retro, Minimal iOS, Cyberpunk) + theme default.
/// 5 tabs, ek-line labels, badge, safe area, reduced motion respect.
/// Theme matching sirf suggestion hai — manual choice hamesha jeet-ti hai.
class KadakBottomNav extends StatelessWidget {
  const KadakBottomNav({
    super.key,
    required this.tokens,
    required this.selectedIndex,
    required this.onSelected,
    this.items = defaultItems,
    this.choice = KadakNavChoice.themeDefault,
    this.badges = const {},
    this.reduceMotion = false,
  });

  final KadakTokens tokens;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final List<KadakNavItem> items;

  /// Settings se chuna style — themeDefault matlab theme ke hisaab se
  /// suggest kiya gaya variant.
  final KadakNavChoice choice;

  /// Tab index → badge count (asal, jaise active downloads). 0 = dot.
  final Map<int, int> badges;
  final bool reduceMotion;

  static const defaultItems = [
    KadakNavItem(Icons.home_outlined, Icons.home, 'Home'),
    KadakNavItem(Icons.explore_outlined, Icons.explore, 'Explore'),
    KadakNavItem(Icons.grid_view_outlined, Icons.grid_view, 'Categories'),
    KadakNavItem(Icons.download_outlined, Icons.download, 'My Apps'),
    KadakNavItem(Icons.settings_outlined, Icons.settings, 'Settings'),
  ];

  /// Theme ke hisaab se suggested variant — manual override isse upar hai.
  static KadakNavChoice suggestedFor(KadakTokens t) => switch (t.id) {
    'liquid-glass-blue' ||
    'glassmorphism' ||
    'liquid-glass' => KadakNavChoice.liquidGlass,
    'retro-pixel-sunset' ||
    'pixel-art' ||
    'retro-arcade' => KadakNavChoice.pixelRetro,
    'ninja-orange' ||
    'pirate-blue' ||
    'cursed-purple' ||
    'titan-red' => KadakNavChoice.anime,
    'minimal-store' ||
    'pure-light' ||
    'material-you' => KadakNavChoice.minimalIos,
    'rainbow-neon' || 'cyberpunk-hud' => KadakNavChoice.cyberpunk,
    _ => KadakNavChoice.neonGlass,
  };

  KadakNavChoice get variant =>
      choice == KadakNavChoice.themeDefault ? suggestedFor(tokens) : choice;

  bool get _blurred =>
      variant == KadakNavChoice.liquidGlass ||
      variant == KadakNavChoice.neonGlass;

  double get _radius => switch (variant) {
    KadakNavChoice.pixelRetro => 10,
    KadakNavChoice.cyberpunk => 14,
    KadakNavChoice.anime => 24,
    _ => 999,
  };

  Color get _barColor => switch (variant) {
    KadakNavChoice.minimalIos => const Color(0xFFF2F4F8),
    KadakNavChoice.pixelRetro => const Color(0xFF2A1052),
    KadakNavChoice.cyberpunk => const Color(0xFF070A14),
    KadakNavChoice.anime => tokens.backgroundElevated.withValues(alpha: 0.96),
    KadakNavChoice.liquidGlass => tokens.backgroundElevated.withValues(
      alpha: 0.5,
    ),
    _ => tokens.backgroundElevated.withValues(alpha: 0.72),
  };

  Color get _borderColor => switch (variant) {
    KadakNavChoice.minimalIos => const Color(0xFFD9DEE8),
    KadakNavChoice.pixelRetro => const Color(0xFF9B6BFF),
    KadakNavChoice.cyberpunk => const Color(0xFF00E5FF),
    KadakNavChoice.liquidGlass => tokens.accent.withValues(alpha: 0.65),
    _ => tokens.accent.withValues(alpha: 0.8),
  };

  Color get _inactive => variant == KadakNavChoice.minimalIos
      ? const Color(0xFF3C4658)
      : tokens.textSecondary;

  Color get _selectedFg => switch (variant) {
    KadakNavChoice.minimalIos => Colors.white,
    KadakNavChoice.pixelRetro => const Color(0xFF2A1052),
    KadakNavChoice.cyberpunk => Colors.white,
    _ => tokens.onAccent,
  };

  Color get _selectedBg => switch (variant) {
    KadakNavChoice.minimalIos => const Color(0xFF2F7BFF),
    KadakNavChoice.pixelRetro => const Color(0xFFFFD60A),
    KadakNavChoice.cyberpunk => const Color(0xFFFF2E9E),
    KadakNavChoice.anime => tokens.accent,
    KadakNavChoice.liquidGlass => tokens.accentSecondary,
    _ => tokens.accent,
  };

  IconData _icon(int i, bool selected) {
    if (variant == KadakNavChoice.anime) {
      const animeIcons = [
        Icons.home,
        Icons.auto_awesome,
        Icons.menu_book,
        Icons.bolt,
        Icons.settings,
      ];
      return animeIcons[i % animeIcons.length];
    }
    if (variant == KadakNavChoice.pixelRetro) {
      const pixelIcons = [
        Icons.home,
        Icons.sports_esports,
        Icons.inventory_2,
        Icons.download,
        Icons.settings,
      ];
      return pixelIcons[i % pixelIcons.length];
    }
    if (variant == KadakNavChoice.minimalIos && i == 1) {
      return Icons.search;
    }
    final item = items[i];
    return selected ? item.selectedIcon : item.icon;
  }

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(_radius);
    final bar = Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
      decoration: BoxDecoration(
        gradient: variant == KadakNavChoice.liquidGlass
            ? LinearGradient(
                colors: [
                  tokens.accent.withValues(alpha: 0.35),
                  tokens.accentSecondary.withValues(alpha: 0.45),
                ],
              )
            : variant == KadakNavChoice.cyberpunk
            ? const LinearGradient(
                colors: [Color(0xFF0A1428), Color(0xFF1A0A24)],
              )
            : null,
        color:
            variant == KadakNavChoice.liquidGlass ||
                variant == KadakNavChoice.cyberpunk
            ? null
            : _barColor,
        borderRadius: radius,
        border: Border.all(
          color: _borderColor,
          width: variant == KadakNavChoice.pixelRetro ? 2.2 : 1.4,
        ),
        boxShadow: variant == KadakNavChoice.minimalIos
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.14),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ]
            : [
                BoxShadow(
                  color: _borderColor.withValues(alpha: 0.4),
                  blurRadius: 20,
                ),
              ],
      ),
      child: Row(
        children: [
          for (var i = 0; i < items.length; i++) Expanded(child: _item(i)),
        ],
      ),
    );
    final clipped = ClipRRect(
      borderRadius: radius,
      child: _blurred
          ? BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
              child: bar,
            )
          : bar,
    );
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 6, 14, 10),
        child: clipped,
      ),
    );
  }

  Widget _item(int i) {
    final item = items[i];
    final selected = i == selectedIndex;
    final badge = badges[i];
    final indicatorRadius = switch (variant) {
      KadakNavChoice.pixelRetro => 4.0,
      KadakNavChoice.cyberpunk => 8.0,
      KadakNavChoice.anime => 16.0,
      _ => 999.0,
    };
    return Semantics(
      button: true,
      selected: selected,
      label: badge != null && badge > 0
          ? '${item.label}, $badge naye'
          : item.label,
      child: InkWell(
        onTap: () => onSelected(i),
        borderRadius: BorderRadius.circular(indicatorRadius),
        child: AnimatedContainer(
          duration: reduceMotion
              ? Duration.zero
              : const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 2),
          decoration: BoxDecoration(
            color: selected ? _selectedBg : Colors.transparent,
            gradient: selected && variant == KadakNavChoice.liquidGlass
                ? LinearGradient(
                    colors: [tokens.accent, tokens.accentSecondary],
                  )
                : null,
            borderRadius: BorderRadius.circular(indicatorRadius),
            border: selected && variant == KadakNavChoice.anime
                ? Border.all(color: tokens.accentSecondary, width: 1.4)
                : null,
            boxShadow: selected && variant != KadakNavChoice.minimalIos
                ? [
                    BoxShadow(
                      color: _selectedBg.withValues(alpha: 0.55),
                      blurRadius: 14,
                    ),
                  ]
                : null,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  AnimatedScale(
                    scale: selected && !reduceMotion ? 1.18 : 1,
                    duration: reduceMotion
                        ? Duration.zero
                        : const Duration(milliseconds: 320),
                    curve: Curves.easeOutBack,
                    child: AnimatedRotation(
                      turns: selected && !reduceMotion ? 0.02 : 0,
                      duration: reduceMotion
                          ? Duration.zero
                          : const Duration(milliseconds: 320),
                      child: Icon(
                        _icon(i, selected),
                        size: 22,
                        color: selected ? _selectedFg : _inactive,
                      ),
                    ),
                  ),
                  if (badge != null)
                    Positioned(
                      right: -9,
                      top: -5,
                      child: Container(
                        constraints: const BoxConstraints(
                          minWidth: 16,
                          minHeight: 16,
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: variant == KadakNavChoice.minimalIos
                              ? const Color(0xFF2F7BFF)
                              : tokens.accent,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: badge > 0
                            ? Text(
                                badge > 99 ? '99+' : '$badge',
                                style: TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w900,
                                  color: variant == KadakNavChoice.minimalIos
                                      ? Colors.white
                                      : tokens.onAccent,
                                ),
                              )
                            : const SizedBox(width: 6, height: 6),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 3),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  item.label,
                  maxLines: 1,
                  softWrap: false,
                  style: TextStyle(
                    fontFamily: variant == KadakNavChoice.pixelRetro
                        ? 'monospace'
                        : tokens.bodyFontFamily,
                    fontSize: 11,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                    color: selected ? _selectedFg : _inactive,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
