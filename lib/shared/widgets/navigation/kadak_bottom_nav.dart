import 'dart:ui';

import 'package:flutter/material.dart';

import '../../../design_system/tokens/kadak_tokens.dart';

class KadakNavItem {
  const KadakNavItem(this.icon, this.selectedIcon, this.label);
  final IconData icon;
  final IconData selectedIcon;
  final String label;
}

/// Bottom nav theme hisaab badalta hai — arcade/pixel chaukor hard
/// shadow, glass/liquid translucent blur, cinematic/minimal/material
/// full-width bar, sketch notebook, rainbow gradient, HUD neon.
/// Labels ek line, kat-te nahi.
class KadakBottomNav extends StatelessWidget {
  const KadakBottomNav({
    super.key,
    required this.tokens,
    required this.selectedIndex,
    required this.onSelected,
    this.items = defaultItems,
    this.choice = KadakNavChoice.themeDefault,
  });

  final KadakTokens tokens;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final List<KadakNavItem> items;

  /// Settings se chuna nav style — themeDefault matlab theme wala.
  final KadakNavChoice choice;

  static const defaultItems = [
    KadakNavItem(Icons.home_outlined, Icons.home, 'Home'),
    KadakNavItem(Icons.explore_outlined, Icons.explore, 'Explore'),
    KadakNavItem(Icons.grid_view_outlined, Icons.grid_view, 'Categories'),
    KadakNavItem(Icons.download_outlined, Icons.download, 'My Apps'),
    KadakNavItem(Icons.settings_outlined, Icons.settings, 'Settings'),
  ];

  KadakNavStyle get _style => switch (choice) {
    KadakNavChoice.themeDefault => tokens.navStyle,
    KadakNavChoice.floatingPill => KadakNavStyle.pill,
    KadakNavChoice.fullBar => KadakNavStyle.cinematic,
    KadakNavChoice.glassDock => KadakNavStyle.glass,
    KadakNavChoice.brutalBlock => KadakNavStyle.arcade,
    KadakNavChoice.centerCircle => KadakNavStyle.hud,
  };

  bool get _fullWidth => switch (_style) {
    KadakNavStyle.cinematic ||
    KadakNavStyle.minimal ||
    KadakNavStyle.material => true,
    _ => false,
  };

  bool get _blurred => switch (_style) {
    KadakNavStyle.glass || KadakNavStyle.liquid => true,
    _ => false,
  };

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(
      choice == KadakNavChoice.floatingPill
          ? 999
          : choice == KadakNavChoice.fullBar
          ? 0
          : choice == KadakNavChoice.brutalBlock
          ? 14
          : tokens.navRadius,
    );
    final bar = Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
      decoration: BoxDecoration(
        gradient: _style == KadakNavStyle.rainbow
            ? LinearGradient(
                colors: [
                  for (final c in tokens.accentGradient)
                    c.withValues(alpha: 0.28),
                ],
              )
            : null,
        color: _style == KadakNavStyle.rainbow
            ? null
            : tokens.backgroundElevated.withValues(
                alpha: _blurred ? 0.55 : 0.97,
              ),
        borderRadius: radius,
        border: Border.all(
          color: choice == KadakNavChoice.brutalBlock
              ? tokens.textPrimary
              : _style == KadakNavStyle.cinematic
              ? tokens.border
              : tokens.border.withValues(
                  alpha: _style == KadakNavStyle.minimal ? 0.6 : 1,
                ),
          width: choice == KadakNavChoice.brutalBlock
              ? 2.2
              : tokens.borderWidth,
        ),
        boxShadow: choice == KadakNavChoice.brutalBlock
            ? [BoxShadow(color: tokens.textPrimary, offset: const Offset(4, 4))]
            : tokens.shadow(),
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
        padding: _fullWidth
            ? EdgeInsets.zero
            : const EdgeInsets.fromLTRB(14, 6, 14, 10),
        child: clipped,
      ),
    );
  }

  Widget _item(int i) {
    final item = items[i];
    if (choice == KadakNavChoice.centerCircle && i == items.length ~/ 2) {
      final selected = i == selectedIndex;
      return Semantics(
        button: true,
        selected: selected,
        label: item.label,
        child: InkWell(
          onTap: () => onSelected(i),
          customBorder: const CircleBorder(),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: tokens.accent,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: tokens.backgroundElevated,
                    width: 3,
                  ),
                  boxShadow: tokens.shadow(strong: true),
                ),
                child: Icon(
                  selected ? item.selectedIcon : item.icon,
                  size: 26,
                  color: tokens.onAccent,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                item.label,
                maxLines: 1,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: selected ? tokens.accent : tokens.textSecondary,
                ),
              ),
            ],
          ),
        ),
      );
    }
    final selected = i == selectedIndex;
    final indicatorRadius = switch (_style) {
      KadakNavStyle.pixel || KadakNavStyle.arcade || KadakNavStyle.hud => 2.0,
      KadakNavStyle.cinematic => 6.0,
      KadakNavStyle.sketch => 12.0,
      _ => 22.0,
    };
    final selectedColor = _style == KadakNavStyle.rainbow
        ? tokens.accentGradient[i % tokens.accentGradient.length]
        : tokens.accent;
    return Semantics(
      button: true,
      selected: selected,
      label: item.label,
      child: InkWell(
        onTap: () => onSelected(i),
        borderRadius: BorderRadius.circular(indicatorRadius),
        child: AnimatedContainer(
          duration: tokens.animationDuration,
          curve: tokens.animationCurve,
          padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 2),
          decoration: BoxDecoration(
            color: selected
                ? selectedColor.withValues(
                    alpha: _style == KadakNavStyle.cinematic ? 0.16 : 0.2,
                  )
                : Colors.transparent,
            borderRadius: BorderRadius.circular(indicatorRadius),
            border: selected && _style != KadakNavStyle.minimal
                ? Border.all(
                    color: selectedColor.withValues(alpha: 0.7),
                    width: tokens.borderWidth,
                  )
                : null,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                selected ? item.selectedIcon : item.icon,
                size: 22,
                color: selected ? selectedColor : tokens.textSecondary,
              ),
              const SizedBox(height: 3),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  item.label,
                  maxLines: 1,
                  softWrap: false,
                  style: TextStyle(
                    fontFamily: tokens.bodyFontFamily,
                    fontSize: 11,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                    color: selected ? selectedColor : tokens.textSecondary,
                  ),
                ),
              ),
              if (selected && _style == KadakNavStyle.cinematic) ...[
                const SizedBox(height: 3),
                Container(
                  width: 22,
                  height: 3,
                  decoration: BoxDecoration(
                    color: tokens.accent,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
