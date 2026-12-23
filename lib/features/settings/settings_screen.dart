import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/configuration/app_config.dart';
import '../../design_system/themes/kadak_themes.dart';
import '../../design_system/themes/themed_background.dart';
import '../../design_system/tokens/kadak_tokens.dart';
import '../../design_system/typography/kadak_typography.dart';
import '../../shared/providers/app_providers.dart';
import '../../shared/widgets/cards/card_animation.dart';
import '../../shared/widgets/cards/kadak_cards.dart';
import '../../shared/widgets/dialogs/kadak_dialogs.dart';
import '../../shared/widgets/navigation/kadak_bottom_nav.dart';
import '../../shared/widgets/progress/download_animation.dart';
import '../../shared/widgets/settings/settings_tiles.dart';
import '../downloads/update_service.dart';

/// Settings — appearance, motion, downloads, notifications, account,
/// tools, about. Har control asal persist hota hai.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = ref.watch(themeProvider);
    final font = ref.watch(fontProvider);
    final settings = ref.watch(settingsProvider);
    final auth = ref.watch(authProvider);
    final text = Theme.of(context).textTheme;
    void update(SettingsState next) =>
        ref.read(settingsProvider.notifier).update(next);

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 28),
          children: [
            Text(
              'Settings',
              style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w900),
            ),
            SettingsSection(title: 'Account', tokens: tokens),
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Image.asset(
                KadakAssets.member(1),
                height: 104,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            ),
            const SizedBox(height: 10),
            GlassCard(
              tokens: tokens,
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: tokens.accent.withValues(alpha: 0.2),
                    child: Icon(Icons.person, color: tokens.accent, size: 28),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          auth.isGuest ? 'Guest Profile' : auth.displayName,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                          ),
                        ),
                        Text(
                          auth.isGuest
                              ? 'Guest mode — pura app chal raha hai'
                              : auth.isSignedIn
                              ? 'Signed in'
                              : 'Sign in nahi hai',
                          style: TextStyle(color: tokens.textSecondary),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            if (auth.isGuest || !auth.isSignedIn)
              SettingsNavTile(
                title: 'Create Account / Sign in',
                subtitle: 'Guest data link karke account banao',
                icon: Icons.account_circle_outlined,
                tokens: tokens,
                onTap: () => context.push('/auth'),
              )
            else
              SettingsNavTile(
                title: 'Sign Out',
                subtitle: 'Is device se bahar niklo',
                icon: Icons.logout,
                tokens: tokens,
                onTap: () async {
                  final ok = await showConfirmDialog(
                    context,
                    tokens: tokens,
                    title: 'Sign out karein?',
                    message: 'Bookmarks aur settings is device par rahenge.',
                    confirmLabel: 'Sign Out',
                  );
                  if (ok) await ref.read(authProvider.notifier).signOut();
                },
              ),
            SettingsSection(title: 'Appearance', tokens: tokens),
            SettingsNavTile(
              title: 'Themes',
              subtitle:
                  'Abhi: ${tokens.name} • ${KadakThemes.all.length} themes',
              icon: Icons.palette_outlined,
              tokens: tokens,
              onTap: () => context.push('/themes'),
            ),
            SettingsNavTile(
              title: 'Wallpaper Backgrounds',
              subtitle: '12 anime aur abstract wallpapers',
              icon: Icons.wallpaper_outlined,
              tokens: tokens,
              onTap: () => context.push('/wallpapers'),
            ),
            Text('Font', style: text.titleMedium),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final f in KadakFonts.all)
                  ChoiceChip(
                    label: Text(f),
                    selected: f == font,
                    onSelected: (_) =>
                        ref.read(fontProvider.notifier).select(f),
                  ),
              ],
            ),
            const _StyleSelectors(),
            SettingsSection(title: 'Motion', tokens: tokens),
            SettingsSwitchTile(
              title: 'Reduce Motion',
              subtitle: 'Decorative animation band, sirf halka fade',
              icon: Icons.motion_photos_off_outlined,
              tokens: tokens,
              value: settings.reduceMotion,
              onChanged: (v) => update(settings.copyWith(reduceMotion: v)),
            ),
            Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Animation Intensity',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    Slider(
                      value: settings.animationIntensity,
                      activeColor: tokens.accent,
                      onChanged: (v) =>
                          update(settings.copyWith(animationIntensity: v)),
                    ),
                  ],
                ),
              ),
            ),
            SettingsNavTile(
              title: 'Follow Tech Kadak',
              subtitle: 'Instagram follow aur YouTube subscribe card',
              icon: Icons.favorite_outline,
              tokens: tokens,
              onTap: () => context.push('/social?from=settings'),
            ),
            SettingsNavTile(
              title: 'Replay App Tour',
              subtitle: 'Onboarding dobara dekho, data nahi udega',
              icon: Icons.replay,
              tokens: tokens,
              onTap: () => context.go('/welcome'),
            ),
            SettingsSection(title: 'Downloads', tokens: tokens),
            SettingsSwitchTile(
              title: 'Wi-Fi Only Downloads',
              subtitle: 'Mobile data par download nahi hoga',
              icon: Icons.wifi,
              tokens: tokens,
              value: settings.wifiOnlyDownloads,
              onChanged: (v) => update(settings.copyWith(wifiOnlyDownloads: v)),
            ),
            SettingsSwitchTile(
              title: 'Download Notifications',
              subtitle: 'Download pura hone par batao',
              icon: Icons.download_done,
              tokens: tokens,
              value: settings.downloadNotifications,
              onChanged: (v) =>
                  update(settings.copyWith(downloadNotifications: v)),
            ),
            SettingsNavTile(
              title: 'Update Center',
              subtitle: 'Kadak Store aur apps ke updates',
              icon: Icons.system_update,
              tokens: tokens,
              onTap: () => context.push('/updates'),
            ),
            SettingsSection(title: 'Notifications', tokens: tokens),
            SettingsSwitchTile(
              title: 'Update Notifications',
              subtitle: 'Naya version aane par pop-up dikhao',
              icon: Icons.notifications_outlined,
              tokens: tokens,
              value: settings.updateNotifications,
              onChanged: (v) =>
                  update(settings.copyWith(updateNotifications: v)),
            ),
            SettingsSection(title: 'Tools', tokens: tokens),
            SettingsNavTile(
              title: 'Miku Browser',
              subtitle: 'App ke andar secure browser',
              icon: Icons.language,
              tokens: tokens,
              onTap: () => context.push('/browser'),
            ),
            SettingsNavTile(
              title: 'Kadak Cleaner',
              subtitle: 'Sirf apni cache, confirm karke saaf',
              icon: Icons.cleaning_services_outlined,
              tokens: tokens,
              onTap: () => context.push('/cleaner'),
            ),
            SettingsSection(title: 'About', tokens: tokens),
            GlassCard(
              tokens: tokens,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Kadak Store',
                    style: text.titleLarge?.copyWith(
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  Text('By Tech Kadak', style: text.bodyMedium),
                  const SizedBox(height: 8),
                  Text(
                    'Founder & Developer: Rohit Saini',
                    style: text.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    'Version ${KadakVersion.current}',
                    style: text.bodySmall,
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final (label, url) in [
                        ('Website', AppConfig.websiteUrl),
                        ('Instagram', AppConfig.instagramUrl),
                        ('YouTube', AppConfig.youtubeUrl),
                        ('Telegram', AppConfig.telegramUrl),
                        ('GitHub', AppConfig.githubUrl),
                      ])
                        ActionChip(
                          label: Text(label),
                          onPressed: () => launchUrl(
                            Uri.parse(url),
                            mode: LaunchMode.externalApplication,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Made with care by Rohit Saini',
                    style: TextStyle(color: tokens.textMuted),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            SettingsNavTile(
              title: 'Reset Settings',
              subtitle: 'Theme/font/motion default par wapas',
              icon: Icons.restart_alt,
              tokens: tokens,
              onTap: () async {
                final ok = await showConfirmDialog(
                  context,
                  tokens: tokens,
                  title: 'Settings reset karein?',
                  message: 'Bookmarks, downloads aur account bache rahenge.',
                  confirmLabel: 'Reset karo',
                );
                if (ok) await ref.read(settingsProvider.notifier).reset();
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// Style selectors — downloading animation, nav bar, card animation, headline.
/// Har option ka live preview, select par turant apply + persist.
class _StyleSelectors extends ConsumerWidget {
  const _StyleSelectors();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = ref.watch(themeProvider);
    final settings = ref.watch(settingsProvider);
    void update(SettingsState next) =>
        ref.read(settingsProvider.notifier).update(next);
    final text = Theme.of(context).textTheme;

    Widget selector<T>({
      required String title,
      required List<T> options,
      required T selected,
      required String Function(T) label,
      required Widget Function(T) preview,
      required void Function(T) onSelect,
    }) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 18),
          Text(title, style: text.titleMedium),
          const SizedBox(height: 8),
          SizedBox(
            height: 118,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: options.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (context, i) {
                final option = options[i];
                final isSelected = option == selected;
                return Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () => onSelect(option),
                    borderRadius: tokens.cardBorderRadius,
                    child: Container(
                      width: 132,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: tokens.cardColor,
                        borderRadius: tokens.cardBorderRadius,
                        border: Border.all(
                          color: isSelected ? tokens.accent : tokens.border,
                          width: isSelected ? 2.2 : tokens.borderWidth,
                        ),
                        boxShadow: isSelected ? tokens.shadow() : null,
                      ),
                      child: Column(
                        children: [
                          Expanded(child: Center(child: preview(option))),
                          const SizedBox(height: 6),
                          Text(
                            label(option),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: isSelected
                                  ? tokens.accent
                                  : tokens.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        selector<KadakDownloadStyle>(
          title: 'Downloading Animation (5 styles)',
          options: KadakDownloadStyle.values,
          selected: settings.downloadStyle,
          label: (o) => o.label,
          preview: (o) => KadakDownloadAnimation(
            tokens: tokens,
            style: o,
            fraction: 0.65,
            size: 58,
          ),
          onSelect: (o) => update(settings.copyWith(downloadStyle: o)),
        ),
        selector<KadakNavChoice>(
          title: 'Navigation Bar Style (6 styles)',
          options: KadakNavChoice.values,
          selected: settings.navChoice,
          label: (o) => o.label,
          preview: (o) => IgnorePointer(
            child: Transform.scale(
              scale: 0.42,
              child: SizedBox(
                width: 300,
                child: KadakBottomNav(
                  tokens: tokens,
                  choice: o,
                  selectedIndex: 0,
                  onSelected: (_) {},
                ),
              ),
            ),
          ),
          onSelect: (o) => update(settings.copyWith(navChoice: o)),
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(
            'Theme ke hisaab se suggested: '
            '${KadakBottomNav.suggestedFor(tokens).label} — '
            'Theme Default chuno toh wahi lagega, apni pasand chuno '
            'toh woh hamesha rahegi.',
            style: text.bodySmall,
          ),
        ),
        selector<KadakCardAnimationStyle>(
          title: 'Card Animation (10 styles)',
          options: KadakCardAnimationStyle.values,
          selected: settings.cardAnimationStyle,
          label: (o) => o.label,
          preview: (o) => KadakCardAnimationPreview(
            // Select karte hi usi preview ka animation replay hota hai.
            key: ValueKey('${o.name}-${settings.cardAnimationStyle == o}'),
            tokens: tokens,
            style: o,
          ),
          onSelect: (o) => update(settings.copyWith(cardAnimationStyle: o)),
        ),
        Text(settings.cardAnimationStyle.description, style: text.bodySmall),
        selector<KadakHeadlineStyle>(
          title: 'Headline Style (5 styles)',
          options: KadakHeadlineStyle.values,
          selected: settings.headlineStyle,
          label: (o) => o.label,
          preview: (o) => _HeadlinePreview(tokens: tokens, style: o),
          onSelect: (o) => update(settings.copyWith(headlineStyle: o)),
        ),
        const SizedBox(height: 4),
        Text(
          'Preview mein download 65% dikhaya hai, asal download mein '
          'asal progress chalega.',
          style: text.bodySmall,
        ),
      ],
    );
  }
}

class _HeadlinePreview extends StatelessWidget {
  const _HeadlinePreview({required this.tokens, required this.style});
  final KadakTokens tokens;
  final KadakHeadlineStyle style;

  @override
  Widget build(BuildContext context) {
    final base = TextStyle(
      fontSize: 19,
      color: tokens.textPrimary,
      fontWeight: FontWeight.w900,
    );
    final styled = switch (style) {
      KadakHeadlineStyle.bold => base,
      KadakHeadlineStyle.serif => base.copyWith(
        fontFamily: 'serif',
        fontWeight: FontWeight.w700,
      ),
      KadakHeadlineStyle.neonGlow => base.copyWith(
        color: tokens.accent,
        shadows: [
          Shadow(color: tokens.accent.withValues(alpha: 0.8), blurRadius: 12),
        ],
      ),
      KadakHeadlineStyle.outline => TextStyle(
        fontSize: 19,
        fontWeight: FontWeight.w900,
        foreground: Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = tokens.textPrimary,
      ),
      KadakHeadlineStyle.marker => base.copyWith(
        color: tokens.isLight ? tokens.textPrimary : tokens.onAccent,
      ),
    };
    final text = Text('Daily Apps', style: styled);
    if (style != KadakHeadlineStyle.marker) return text;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: tokens.accent,
        borderRadius: BorderRadius.circular(6),
      ),
      child: text,
    );
  }
}

/// Themes gallery — upar carousel, neeche grid. Tap par bada live
/// preview, Apply dabane par poora app usi style mein badal jata hai.
class ThemesScreen extends ConsumerWidget {
  const ThemesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = ref.watch(themeProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Themes')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 28),
        children: [
          Text(
            'Complete UI Themes',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 4),
          Text(
            'Har theme poora app badal deta hai — sirf rang nahi.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 240,
            child: PageView.builder(
              controller: PageController(viewportFraction: 0.72),
              itemCount: KadakThemes.completeUiThemes.length,
              itemBuilder: (context, i) {
                final theme = KadakThemes.completeUiThemes[i];
                return Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: _ThemeCard(
                    theme: theme,
                    selected: theme.id == tokens.id,
                    large: true,
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 22),
          Text('Classic Themes', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 14,
              mainAxisSpacing: 14,
              childAspectRatio: 0.78,
            ),
            itemCount: KadakThemes.classicThemes.length,
            itemBuilder: (context, i) {
              final theme = KadakThemes.classicThemes[i];
              return _ThemeCard(theme: theme, selected: theme.id == tokens.id);
            },
          ),
        ],
      ),
    );
  }
}

class _ThemeCard extends StatelessWidget {
  const _ThemeCard({
    required this.theme,
    required this.selected,
    this.large = false,
  });

  final KadakTokens theme;
  final bool selected;
  final bool large;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => _ThemePreviewScreen(theme: theme),
          ),
        ),
        borderRadius: theme.cardBorderRadius,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: theme.cardBorderRadius,
            border: Border.all(
              color: selected ? theme.accent : theme.border,
              width: selected ? 2.4 : theme.borderWidth,
            ),
            boxShadow: selected ? theme.shadow(strong: true) : theme.shadow(),
          ),
          clipBehavior: Clip.antiAlias,
          child: ThemedBackground(
            tokens: theme,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: _MiniHomePreview(theme: theme)),
                  const SizedBox(height: 10),
                  Text(
                    theme.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: theme.headingFontFamily,
                      color: theme.textPrimary,
                      fontWeight: theme.headingWeight,
                      fontSize: large ? 17 : 15,
                    ),
                  ),
                  if (theme.description.isNotEmpty)
                    Text(
                      theme.description,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: theme.textSecondary,
                        fontSize: 11.5,
                      ),
                    ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      _MiniChip(theme: theme, label: theme.brightnessLabel),
                      const SizedBox(width: 6),
                      Expanded(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerRight,
                          child: Text(
                            selected ? '● Applied' : 'Preview →',
                            maxLines: 1,
                            style: TextStyle(
                              color: selected ? theme.accent : theme.textMuted,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MiniChip extends StatelessWidget {
  const _MiniChip({required this.theme, required this.label});
  final KadakTokens theme;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: theme.raisedColor,
        borderRadius: theme.buttonBorderRadius,
        border: Border.all(color: theme.border, width: theme.borderWidth),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: theme.textSecondary,
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// Theme ki miniature home UI — header, hero, tiles, card, nav.
class _MiniHomePreview extends StatelessWidget {
  const _MiniHomePreview({required this.theme});
  final KadakTokens theme;

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.contain,
      alignment: Alignment.topCenter,
      child: SizedBox(width: 230, height: 220, child: _content()),
    );
  }

  Widget _content() {
    Widget bar(double w, double h, Color c) => Container(
      width: w,
      height: h,
      decoration: BoxDecoration(
        color: c,
        borderRadius: BorderRadius.circular(h / 2),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                color: theme.accent,
                borderRadius: BorderRadius.circular(theme.cardRadius * 0.4),
                border: Border.all(
                  color: theme.border,
                  width: theme.borderWidth,
                ),
              ),
              child: Icon(Icons.apps, size: 13, color: theme.onAccent),
            ),
            const SizedBox(width: 7),
            bar(64, 9, theme.textPrimary),
            const Spacer(),
            Icon(Icons.search, size: 15, color: theme.textSecondary),
          ],
        ),
        const SizedBox(height: 9),
        Container(
          height: 52,
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: theme.accentGradient),
            borderRadius: theme.cardBorderRadius,
            border: Border.all(color: theme.border, width: theme.borderWidth),
            boxShadow: theme.shadow(),
          ),
          padding: const EdgeInsets.all(9),
          alignment: Alignment.bottomLeft,
          child: Text(
            'Daily Best Apps',
            style: TextStyle(
              fontFamily: theme.headingFontFamily,
              color: theme.onAccent,
              fontWeight: theme.headingWeight,
              fontSize: 12,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            for (var i = 0; i < 4; i++) ...[
              if (i > 0) const SizedBox(width: 6),
              Expanded(
                child: Container(
                  height: 30,
                  decoration: BoxDecoration(
                    color: theme.cardColor,
                    borderRadius: theme.cardBorderRadius,
                    border: Border.all(
                      color: theme.border,
                      width: theme.borderWidth,
                    ),
                    boxShadow: theme.hardShadow ? theme.shadow() : null,
                  ),
                  child: Icon(
                    [
                      Icons.grid_view,
                      Icons.sports_esports,
                      Icons.system_update,
                      Icons.layers,
                    ][i],
                    size: 15,
                    color: i == 0 ? theme.accent : theme.textPrimary,
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: theme.cardColor,
            borderRadius: theme.cardBorderRadius,
            border: Border.all(color: theme.border, width: theme.borderWidth),
            boxShadow: theme.hardShadow ? theme.shadow() : null,
          ),
          child: Row(
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: theme.raisedColor,
                  borderRadius: BorderRadius.circular(theme.cardRadius * 0.4),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    bar(70, 8, theme.textPrimary),
                    const SizedBox(height: 5),
                    bar(46, 6, theme.textMuted),
                  ],
                ),
              ),
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: theme.accent,
                  borderRadius: theme.buttonBorderRadius,
                ),
                child: Icon(Icons.download, size: 14, color: theme.onAccent),
              ),
            ],
          ),
        ),
        const Spacer(),
        Container(
          height: 30,
          decoration: BoxDecoration(
            color: theme.backgroundElevated.withValues(alpha: 0.95),
            borderRadius: BorderRadius.circular(theme.navRadius),
            border: Border.all(color: theme.border, width: theme.borderWidth),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              for (var i = 0; i < 5; i++)
                Icon(
                  [
                    Icons.home,
                    Icons.explore,
                    Icons.grid_view,
                    Icons.download,
                    Icons.settings,
                  ][i],
                  size: 15,
                  color: i == 0 ? theme.accent : theme.textSecondary,
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Bada live preview — Apply dabane par theme lagta hai.
class _ThemePreviewScreen extends ConsumerWidget {
  const _ThemePreviewScreen({required this.theme});
  final KadakTokens theme;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(themeProvider);
    final applied = current.id == theme.id;
    return Scaffold(
      appBar: AppBar(title: Text(theme.name)),
      body: ThemedBackground(
        tokens: theme,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  theme.name,
                  style: TextStyle(
                    fontFamily: theme.headingFontFamily,
                    fontSize: 28,
                    fontWeight: theme.headingWeight,
                    letterSpacing: theme.headingLetterSpacing,
                    color: theme.textPrimary,
                  ),
                ),
                if (theme.description.isNotEmpty)
                  Text(
                    theme.description,
                    style: TextStyle(color: theme.textSecondary),
                  ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _MiniChip(theme: theme, label: theme.brightnessLabel),
                    const SizedBox(width: 8),
                    if (applied)
                      _MiniChip(theme: theme, label: '● Currently Applied'),
                  ],
                ),
                const SizedBox(height: 18),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      borderRadius: theme.cardBorderRadius,
                      border: Border.all(
                        color: theme.border,
                        width: theme.borderWidth,
                      ),
                      boxShadow: theme.shadow(strong: true),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: ThemedBackground(
                      tokens: theme,
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: _MiniHomePreview(theme: theme),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(context).pop(),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: theme.textPrimary,
                          side: BorderSide(
                            color: theme.border,
                            width: theme.borderWidth,
                          ),
                          minimumSize: const Size.fromHeight(52),
                          shape: RoundedRectangleBorder(
                            borderRadius: theme.buttonBorderRadius,
                          ),
                        ),
                        child: const Text('Back'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: FilledButton(
                        onPressed: applied
                            ? null
                            : () async {
                                await ref
                                    .read(themeProvider.notifier)
                                    .select(theme);
                                if (context.mounted) {
                                  Navigator.of(context).pop();
                                }
                              },
                        style: FilledButton.styleFrom(
                          backgroundColor: theme.accent,
                          foregroundColor: theme.onAccent,
                          minimumSize: const Size.fromHeight(52),
                          shape: RoundedRectangleBorder(
                            borderRadius: theme.buttonBorderRadius,
                            side: theme.hardShadow
                                ? BorderSide(
                                    color: theme.border,
                                    width: theme.borderWidth,
                                  )
                                : BorderSide.none,
                          ),
                        ),
                        child: Text(applied ? 'Applied Hai' : 'Apply Theme'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
