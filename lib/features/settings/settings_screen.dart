import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/configuration/app_config.dart';
import '../../design_system/themes/kadak_themes.dart';
import '../../design_system/typography/kadak_typography.dart';
import '../../shared/providers/app_providers.dart';
import '../../shared/widgets/cards/kadak_cards.dart';
import '../../shared/widgets/dialogs/kadak_dialogs.dart';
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
              subtitle: 'Abhi: ${tokens.name} • 9 themes',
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

/// Themes gallery — preview card, tap par turant apply + persist.
class ThemesScreen extends ConsumerWidget {
  const ThemesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = ref.watch(themeProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Themes')),
      body: GridView.builder(
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 28),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 14,
          mainAxisSpacing: 14,
          childAspectRatio: 0.82,
        ),
        itemCount: KadakThemes.all.length,
        itemBuilder: (context, i) {
          final theme = KadakThemes.all[i];
          final selected = theme.id == tokens.id;
          return Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => ref.read(themeProvider.notifier).select(theme),
              borderRadius: BorderRadius.circular(20),
              child: Container(
                decoration: BoxDecoration(
                  color: theme.background,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: selected ? theme.accent : theme.border,
                    width: selected ? 2 : 1,
                  ),
                  boxShadow: selected
                      ? [
                          BoxShadow(
                            color: theme.accent.withValues(alpha: 0.35),
                            blurRadius: 18,
                          ),
                        ]
                      : null,
                ),
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Stack(
                        children: [
                          Image.asset(
                            KadakAssets.themeBackground(i + 1),
                            height: 74,
                            width: double.infinity,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => Container(
                              height: 74,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [theme.accent, theme.accentSecondary],
                                ),
                              ),
                            ),
                          ),
                          Positioned.fill(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Colors.transparent,
                                    theme.accent.withValues(alpha: 0.45),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      height: 34,
                      decoration: BoxDecoration(
                        color: theme.surface,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: theme.border),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Aa  Kadak',
                        style: TextStyle(
                          color: theme.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const Spacer(),
                    Text(
                      theme.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: theme.textPrimary,
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      selected ? '● Selected' : 'Tap karke lagao',
                      style: TextStyle(
                        color: selected ? theme.accent : theme.textMuted,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
