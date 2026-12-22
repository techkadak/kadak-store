import 'package:flutter/material.dart';

import '../../../design_system/tokens/kadak_tokens.dart';

class KadakNavItem {
  const KadakNavItem(this.icon, this.selectedIcon, this.label);
  final IconData icon;
  final IconData selectedIcon;
  final String label;
}

/// Reference wala pill bottom nav — Home/Explore/Categories/My Apps/Settings.
/// Labels ek line, kat-te nahi; active pink glow pill ke andar.
class KadakBottomNav extends StatelessWidget {
  const KadakBottomNav({
    super.key,
    required this.tokens,
    required this.selectedIndex,
    required this.onSelected,
    this.items = defaultItems,
  });

  final KadakTokens tokens;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final List<KadakNavItem> items;

  static const defaultItems = [
    KadakNavItem(Icons.home_outlined, Icons.home, 'Home'),
    KadakNavItem(Icons.explore_outlined, Icons.explore, 'Explore'),
    KadakNavItem(Icons.grid_view_outlined, Icons.grid_view, 'Categories'),
    KadakNavItem(Icons.download_outlined, Icons.download, 'My Apps'),
    KadakNavItem(Icons.settings_outlined, Icons.settings, 'Settings'),
  ];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsets.fromLTRB(14, 6, 14, 10),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
        decoration: BoxDecoration(
          color: tokens.backgroundElevated.withValues(alpha: 0.96),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: tokens.border),
          boxShadow: [
            BoxShadow(
              color: tokens.accent.withValues(alpha: 0.14),
              blurRadius: 22,
            ),
          ],
        ),
        child: Row(
          children: [
            for (var i = 0; i < items.length; i++) Expanded(child: _item(i)),
          ],
        ),
      ),
    );
  }

  Widget _item(int i) {
    final item = items[i];
    final selected = i == selectedIndex;
    return Semantics(
      button: true,
      selected: selected,
      label: item.label,
      child: InkWell(
        onTap: () => onSelected(i),
        borderRadius: BorderRadius.circular(22),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 2),
          decoration: BoxDecoration(
            color: selected
                ? tokens.accent.withValues(alpha: 0.18)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(22),
            border: selected
                ? Border.all(color: tokens.accent.withValues(alpha: 0.65))
                : null,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                selected ? item.selectedIcon : item.icon,
                size: 22,
                color: selected ? tokens.accent : tokens.textSecondary,
              ),
              const SizedBox(height: 3),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  item.label,
                  maxLines: 1,
                  softWrap: false,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                    color: selected ? tokens.accent : tokens.textSecondary,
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
