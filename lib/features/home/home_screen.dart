import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/configuration/app_config.dart';
import '../../core/utilities/format.dart';
import '../../design_system/components/state_views.dart';
import '../../design_system/tokens/kadak_tokens.dart';
import '../../shared/models/catalog_app.dart';
import '../../shared/providers/app_providers.dart';
import '../../shared/widgets/app_icon.dart';
import '../../shared/widgets/cards/card_animation.dart';
import '../../shared/widgets/cards/kadak_cards.dart';
import '../../shared/widgets/dialogs/kadak_dialogs.dart';
import '../../shared/widgets/effects/kadak_effects.dart';
import '../onboarding/onboarding_screens.dart';

/// Home — reference structure: header, Hi Rohit, search, ticker,
/// highlight hero, 6 tiles, Today's New Apps, Trending, sections.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  bool _updateChecked = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkSelfUpdate());
  }

  Future<void> _checkSelfUpdate() async {
    if (_updateChecked) return;
    _updateChecked = true;
    final settings = ref.read(settingsProvider);
    if (!settings.updateNotifications) return;
    final info = await ref.read(selfUpdateProvider.future);
    if (!mounted || info == null) return;
    final prefs = await ref.read(preferencesProvider.future);
    if (!mounted || prefs.dismissedUpdateVersion == info.version) return;
    final tokens = ref.read(themeProvider);
    final installed = await ref.read(installedVersionProvider.future);
    if (!mounted) return;
    await showUpdateDialog(
      context,
      tokens: tokens,
      appName: 'Kadak Store',
      installedVersion: installed,
      latestVersion: info.version,
      changelog: info.changelog,
      sizeLabel: info.apkSizeBytes == null
          ? null
          : formatBytes(info.apkSizeBytes),
      onDownload: () {
        if (info.apkUrl != null) {
          ref
              .read(downloadManagerProvider)
              .startTask(
                slug: 'kadak-store-self',
                name: 'Kadak Store',
                url: info.apkUrl!,
                version: info.version,
                totalBytes: info.apkSizeBytes,
              );
          context.go('/my-apps');
        }
      },
      onLater: () => prefs.setDismissedUpdateVersion(info.version),
    );
  }

  Future<void> _download(CatalogApp app) async {
    if (app.pcOnly || !app.hasDirectApk) {
      context.push('/app/${app.slug}');
      return;
    }
    ref.read(downloadManagerProvider).startApp(app);
    if (mounted) context.go('/my-apps');
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ref.watch(themeProvider);
    final catalogAsync = ref.watch(catalogProvider);
    return Scaffold(
      body: SafeArea(
        child: catalogAsync.when(
          loading: () => Center(
            child: KadakLoadingShowcase(
              tokens: tokens,
              label: 'Apps aa rahe hain…',
            ),
          ),
          error: (error, _) => EmptyState(
            tokens: tokens,
            title: 'Catalog nahi aaya',
            message: 'Internet check karke dobara try karo.',
            actionLabel: 'Dobara try karo',
            onAction: () => ref.invalidate(catalogProvider),
          ),
          data: (catalog) => RefreshIndicator(
            onRefresh: () async => ref.invalidate(catalogProvider),
            child: _HomeBody(
              catalog: catalog,
              tokens: tokens,
              onDownload: _download,
            ),
          ),
        ),
      ),
    );
  }
}

class _HomeBody extends StatelessWidget {
  const _HomeBody({
    required this.catalog,
    required this.tokens,
    required this.onDownload,
  });

  final Catalog catalog;
  final KadakTokens tokens;
  final Future<void> Function(CatalogApp) onDownload;

  @override
  Widget build(BuildContext context) {
    final pick = catalog.todaysPick;
    final daily = catalog.dailyUpdates.take(10).toList();
    final newToday = catalog.newToday;
    final top3 = catalog.leaderboard(limit: 3);
    final heroApps = catalog.trendingApps.isNotEmpty
        ? catalog.trendingApps.take(5).toList()
        : catalog.dailyUpdates.take(5).toList();
    final todaysApps = newToday.isNotEmpty
        ? newToday
        : catalog.dailyUpdates.take(8).toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 28),
      children: [
        _Header(tokens: tokens),
        const SizedBox(height: 16),
        _Greeting(tokens: tokens),
        const SizedBox(height: 14),
        _SearchPill(tokens: tokens),
        const SizedBox(height: 12),
        _Ticker(
          tokens: tokens,
          label: newToday.isNotEmpty ? 'New Apps Today:' : 'Latest Apps:',
          apps: todaysApps.take(6).toList(),
        ),
        const SizedBox(height: 16),
        AnimatedKadakCard(
          tokens: tokens,
          child: _HeroHighlight(
            tokens: tokens,
            count: heroApps.length >= 10 ? 10 : heroApps.length,
          ),
        ),
        const SizedBox(height: 16),
        _Tiles(tokens: tokens),
        const SizedBox(height: 22),
        KadakSectionHeader(
          title: newToday.isNotEmpty ? "Today's New Apps" : 'Latest Apps',
          subtitle: newToday.isNotEmpty
              ? '${newToday.length} naye apps aaj • asal catalog se'
              : 'Sabse naye catalog apps',
          icon: Icons.local_fire_department,
          tokens: tokens,
          onViewAll: () => context.push('/list/daily'),
        ),
        const SizedBox(height: 12),
        _TodaysAppsCarousel(
          apps: todaysApps,
          tokens: tokens,
          onDownload: onDownload,
        ),
        const SizedBox(height: 22),
        KadakSectionHeader(
          title: 'Trending Apps',
          subtitle: catalog.trendingApps.isEmpty
              ? 'Asal catalog signals se'
              : '${catalog.trendingApps.length} trending apps • asal catalog se',
          icon: Icons.workspace_premium,
          tokens: tokens,
          onViewAll: () => context.go('/explore'),
        ),
        const SizedBox(height: 12),
        AnimatedKadakCard(
          tokens: tokens,
          index: 1,
          child: _TrendingBanner(tokens: tokens),
        ),
        if (pick != null) ...[
          const SizedBox(height: 22),
          AnimatedKadakCard(
            tokens: tokens,
            index: 2,
            child: _TodaysAppCard(app: pick, tokens: tokens),
          ),
        ],
        const SizedBox(height: 24),
        KadakSectionHeader(
          title: 'Editor Picks',
          subtitle: 'Asal catalog signals se chune hue',
          icon: Icons.verified,
          tokens: tokens,
          onViewAll: () => context.go('/explore'),
        ),
        const SizedBox(height: 12),
        for (final app in catalog.editorPicks.take(4)) ...[
          CompactAppCard(
            app: app,
            tokens: tokens,
            onTap: () => context.push('/app/${app.slug}'),
            onDownload: () => onDownload(app),
          ),
          const SizedBox(height: 10),
        ],
        const SizedBox(height: 14),
        KadakSectionHeader(
          title: 'Android Apps',
          subtitle: '${catalog.androidApps.length} Android apps catalog mein',
          icon: Icons.android,
          tokens: tokens,
          onViewAll: () => context.push('/list/apps'),
        ),
        const SizedBox(height: 12),
        for (final app in catalog.androidApps.take(4)) ...[
          CompactAppCard(
            app: app,
            tokens: tokens,
            onTap: () => context.push('/app/${app.slug}'),
            onDownload: () => onDownload(app),
          ),
          const SizedBox(height: 10),
        ],
        const SizedBox(height: 14),
        KadakSectionHeader(
          title: 'PC Software',
          subtitle: catalog.pcApps.isEmpty
              ? 'Catalog mein abhi PC software nahi hai'
              : '${catalog.pcApps.length} PC software • official page se',
          icon: Icons.computer,
          tokens: tokens,
          onViewAll: catalog.pcApps.isEmpty
              ? null
              : () => context.push('/list/pc'),
        ),
        const SizedBox(height: 12),
        if (catalog.pcApps.isEmpty)
          GlassCard(
            tokens: tokens,
            child: Text(
              'PC software catalog mein aate hi yahan dikhega — '
              'fake listing kabhi nahi banegi.',
              style: TextStyle(color: tokens.textSecondary),
            ),
          )
        else
          for (final app in catalog.pcApps.take(4)) ...[
            CompactAppCard(
              app: app,
              tokens: tokens,
              onTap: () => context.push('/app/${app.slug}'),
              onDownload: () => onDownload(app),
            ),
            const SizedBox(height: 10),
          ],
        const SizedBox(height: 24),
        KadakSectionHeader(
          title: 'Wallpaper Backgrounds',
          subtitle: 'Anime aur abstract wallpapers',
          icon: Icons.wallpaper,
          tokens: tokens,
          onViewAll: () => context.push('/wallpapers'),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 168,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: 12,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (context, i) => Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => context.push('/wallpapers'),
                borderRadius: tokens.cardBorderRadius,
                child: ClipRRect(
                  borderRadius: tokens.cardBorderRadius,
                  child: Image.asset(
                    KadakAssets.wallpaper(i + 1),
                    width: 96,
                    height: 168,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Container(
                      width: 96,
                      height: 168,
                      color: tokens.surface,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 24),
        KadakSectionHeader(
          title: 'Daily Updates',
          subtitle: 'Fresh apps, every day.',
          icon: Icons.new_releases,
          tokens: tokens,
          onViewAll: () => context.push('/list/daily'),
        ),
        const SizedBox(height: 12),
        for (final app in daily.take(5)) ...[
          CompactAppCard(
            app: app,
            tokens: tokens,
            isNew: catalog.isNewToday(app),
            onTap: () => context.push('/app/${app.slug}'),
            onDownload: () => onDownload(app),
          ),
          const SizedBox(height: 10),
        ],
        const SizedBox(height: 14),
        KadakSectionHeader(
          title: 'New Apps Today',
          subtitle: newToday.isEmpty
              ? 'Aaj koi naya app catalog mein nahi aaya'
              : '${newToday.length} naye apps aaj',
          icon: Icons.local_fire_department,
          tokens: tokens,
          onViewAll: () => context.push('/list/daily'),
        ),
        const SizedBox(height: 12),
        if (newToday.isEmpty)
          GlassCard(
            tokens: tokens,
            child: Text(
              'Not enough data yet — jab aaj ke apps catalog mein '
              'aayenge, yahan NEW badge ke saath dikhenge.',
              style: TextStyle(color: tokens.textSecondary),
            ),
          )
        else
          for (final app in newToday.take(5)) ...[
            CompactAppCard(
              app: app,
              tokens: tokens,
              isNew: true,
              onTap: () => context.push('/app/${app.slug}'),
              onDownload: () => onDownload(app),
            ),
            const SizedBox(height: 10),
          ],
        const SizedBox(height: 14),
        KadakSectionHeader(
          title: 'Top 3 Apps',
          subtitle: 'Asal catalog signals se ranking',
          icon: Icons.emoji_events,
          tokens: tokens,
          onViewAll: () => context.go('/explore'),
        ),
        const SizedBox(height: 12),
        for (final ranked in top3) ...[
          CompactAppCard(
            app: ranked.app,
            tokens: tokens,
            rank: ranked.rank,
            onTap: () => context.push('/app/${ranked.app.slug}'),
            onDownload: () => onDownload(ranked.app),
          ),
          const SizedBox(height: 10),
        ],
        const SizedBox(height: 14),
        KadakSectionHeader(
          title: 'Saare Apps',
          subtitle: '${catalog.apps.length} apps • asal catalog se',
          tokens: tokens,
          onViewAll: () => context.push('/list/apps'),
        ),
        const SizedBox(height: 12),
        for (final app in catalog.apps.take(8)) ...[
          CompactAppCard(
            app: app,
            tokens: tokens,
            onTap: () => context.push('/app/${app.slug}'),
            onDownload: () => onDownload(app),
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

class _Header extends ConsumerWidget {
  const _Header({required this.tokens});
  final KadakTokens tokens;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final downloads = ref.watch(downloadManagerProvider);
    final active = downloads.tasks
        .where((t) => t.status.name == 'downloading')
        .length;
    Widget circleButton(
      IconData icon,
      String tip,
      VoidCallback onTap, {
      bool dot = false,
    }) {
      return Stack(
        clipBehavior: Clip.none,
        children: [
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onTap,
              customBorder: const CircleBorder(),
              child: Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: tokens.cardColor,
                  border: Border.all(
                    color: tokens.accent.withValues(alpha: 0.65),
                    width: 1.3,
                  ),
                ),
                child: Icon(icon, size: 22, color: tokens.accent),
              ),
            ),
          ),
          if (dot)
            Positioned(
              right: 2,
              top: 2,
              child: Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: tokens.accent,
                  shape: BoxShape.circle,
                ),
              ),
            ),
        ],
      );
    }

    return Row(
      children: [
        const KadakLogo(size: 46),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: 'KADAK ',
                        style: TextStyle(
                          fontFamily: tokens.headingFontFamily,
                          fontSize: 21,
                          fontWeight: FontWeight.w900,
                          fontStyle: FontStyle.italic,
                          color: tokens.textPrimary,
                        ),
                      ),
                      TextSpan(
                        text: 'STORE',
                        style: TextStyle(
                          fontFamily: tokens.headingFontFamily,
                          fontSize: 21,
                          fontWeight: FontWeight.w900,
                          fontStyle: FontStyle.italic,
                          color: tokens.accent,
                        ),
                      ),
                    ],
                  ),
                  maxLines: 1,
                ),
              ),
              Text(
                'BY TECH KADAK',
                maxLines: 1,
                style: TextStyle(
                  fontSize: 10,
                  letterSpacing: 2.2,
                  fontWeight: FontWeight.w700,
                  color: tokens.textSecondary,
                ),
              ),
            ],
          ),
        ),
        circleButton(
          Icons.card_giftcard,
          'Themes',
          () => context.push('/themes'),
        ),
        const SizedBox(width: 9),
        circleButton(
          Icons.notifications_none,
          'Updates',
          () => context.push('/updates'),
          dot: active > 0,
        ),
        const SizedBox(width: 9),
        Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => context.go('/settings'),
            customBorder: const CircleBorder(),
            child: Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: tokens.accent, width: 2),
              ),
              clipBehavior: Clip.antiAlias,
              child: Image.asset(
                KadakAssets.character(1),
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) =>
                    Icon(Icons.person, color: tokens.accent),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Greeting extends StatelessWidget {
  const _Greeting({required this.tokens});
  final KadakTokens tokens;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: 'Hi ',
                style: TextStyle(
                  fontFamily: tokens.headingFontFamily,
                  fontSize: 30,
                  fontWeight: FontWeight.w900,
                  color: tokens.textPrimary,
                ),
              ),
              TextSpan(
                text: 'Rohit 👋',
                style: TextStyle(
                  fontFamily: tokens.headingFontFamily,
                  fontSize: 30,
                  fontWeight: FontWeight.w900,
                  color: tokens.accent,
                ),
              ),
            ],
          ),
          maxLines: 1,
        ),
        const SizedBox(height: 3),
        Text(
          'Discover New, Useful & Powerful Android Apps',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 13.5, color: tokens.textSecondary),
        ),
      ],
    );
  }
}

class _SearchPill extends StatelessWidget {
  const _SearchPill({required this.tokens});
  final KadakTokens tokens;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => context.go('/explore'),
        borderRadius: BorderRadius.circular(999),
        child: Container(
          height: 54,
          padding: const EdgeInsets.symmetric(horizontal: 18),
          decoration: BoxDecoration(
            color: tokens.cardColor,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: tokens.accent.withValues(alpha: 0.7),
              width: 1.3,
            ),
            boxShadow: tokens.shadow(),
          ),
          child: Row(
            children: [
              Icon(Icons.search, color: tokens.accent, size: 24),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Search apps, games, tools...',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 15, color: tokens.textSecondary),
                ),
              ),
              Icon(Icons.mic_none, color: tokens.textSecondary, size: 22),
              const SizedBox(width: 14),
              Icon(
                Icons.qr_code_scanner,
                color: tokens.textSecondary,
                size: 22,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Ticker extends StatelessWidget {
  const _Ticker({
    required this.tokens,
    required this.label,
    required this.apps,
  });
  final KadakTokens tokens;
  final String label;
  final List<CatalogApp> apps;

  @override
  Widget build(BuildContext context) {
    final text = apps
        .map(
          (a) => a.latestVersion == null
              ? a.name
              : '${a.name} v${a.latestVersion}',
        )
        .join('   •   ');
    return Container(
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: tokens.cardColor,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: tokens.accent.withValues(alpha: 0.6),
          width: 1.2,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(colors: tokens.accentGradient),
            ),
            child: KadakFloating(
              amplitude: 1.6,
              child: Icon(Icons.bolt, size: 18, color: tokens.onAccent),
            ),
          ),
          const SizedBox(width: 9),
          Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w900,
              color: tokens.accent,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: KadakMarquee(
              text: text,
              style: TextStyle(fontSize: 12.5, color: tokens.textPrimary),
            ),
          ),
          Icon(Icons.double_arrow, size: 17, color: tokens.accent),
        ],
      ),
    );
  }
}

class _HeroHighlight extends StatelessWidget {
  const _HeroHighlight({required this.tokens, required this.count});
  final KadakTokens tokens;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: tokens.heroHeight,
      decoration: BoxDecoration(
        borderRadius: tokens.cardBorderRadius,
        border: Border.all(
          color: tokens.accent.withValues(alpha: 0.75),
          width: 1.5,
        ),
        boxShadow: tokens.shadow(strong: true),
        gradient: LinearGradient(
          colors: [
            tokens.backgroundElevated,
            tokens.surface,
            tokens.accentSecondary.withValues(alpha: 0.35),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            right: 0,
            top: 0,
            bottom: 0,
            width: 190,
            child: Image.asset(
              KadakAssets.hero,
              fit: BoxFit.cover,
              alignment: Alignment.topCenter,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  tokens.background.withValues(alpha: 0.94),
                  tokens.background.withValues(alpha: 0.55),
                  Colors.transparent,
                ],
                stops: const [0, 0.55, 1],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                KadakFloating(
                  amplitude: 2,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: tokens.accent,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      "🔥 Today's Highlight",
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        color: tokens.onAccent,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: 'TOP $count\nNEW ',
                        style: TextStyle(
                          fontFamily: tokens.headingFontFamily,
                          fontSize: 30,
                          height: 1.05,
                          fontWeight: FontWeight.w900,
                          fontStyle: FontStyle.italic,
                          color: tokens.textPrimary,
                        ),
                      ),
                      TextSpan(
                        text: 'ANDROID\nAPPS',
                        style: TextStyle(
                          fontFamily: tokens.headingFontFamily,
                          fontSize: 30,
                          height: 1.05,
                          fontWeight: FontWeight.w900,
                          fontStyle: FontStyle.italic,
                          color: tokens.accent,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  'Handpicked • Free • Powerful',
                  style: TextStyle(fontSize: 12.5, color: tokens.textSecondary),
                ),
                const Spacer(),
                FilledButton.icon(
                  onPressed: () => context.go('/explore'),
                  style: FilledButton.styleFrom(
                    backgroundColor: tokens.accent,
                    foregroundColor: tokens.onAccent,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
                    ),
                    textStyle: const TextStyle(fontWeight: FontWeight.w900),
                  ),
                  icon: const Text('Explore Now'),
                  label: const Icon(Icons.arrow_forward, size: 18),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Tiles extends StatelessWidget {
  const _Tiles({required this.tokens});
  final KadakTokens tokens;

  @override
  Widget build(BuildContext context) {
    final tiles = <(IconData, String, VoidCallback)>[
      (Icons.rocket_launch, 'New Apps', () => context.push('/list/daily')),
      (Icons.sync, 'Updates', () => context.push('/updates')),
      (Icons.emoji_events, 'Top Charts', () => context.go('/explore')),
      (Icons.grid_view, 'Categories', () => context.go('/categories')),
      (Icons.layers, 'Collections', () => context.push('/list/collections')),
      (Icons.palette, 'Themes', () => context.push('/themes')),
    ];
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < tiles.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: AnimatedKadakCard(
              tokens: tokens,
              index: i,
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: tiles[i].$3,
                  borderRadius: tokens.cardBorderRadius,
                  child: Container(
                    height: 82,
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    decoration: BoxDecoration(
                      color: tokens.cardColor,
                      borderRadius: tokens.cardBorderRadius,
                      border: Border.all(
                        color: tokens.accent.withValues(alpha: 0.45),
                        width: 1.1,
                      ),
                      boxShadow: tokens.shadow(),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(tiles[i].$1, size: 26, color: tokens.accent),
                        const SizedBox(height: 7),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            tiles[i].$2,
                            maxLines: 1,
                            softWrap: false,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: tokens.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Today's Apps — swipe card stack (reference videos jaisa):
/// beech wala card seedha, side wale ghume-jhuke peeche dikhte hain.
class _TodaysAppsCarousel extends StatefulWidget {
  const _TodaysAppsCarousel({
    required this.apps,
    required this.tokens,
    required this.onDownload,
  });

  final List<CatalogApp> apps;
  final KadakTokens tokens;
  final Future<void> Function(CatalogApp) onDownload;

  @override
  State<_TodaysAppsCarousel> createState() => _TodaysAppsCarouselState();
}

class _TodaysAppsCarouselState extends State<_TodaysAppsCarousel> {
  final _controller = PageController(viewportFraction: 0.42);
  double _page = 0;

  @override
  void initState() {
    super.initState();
    _controller.addListener(() {
      if (!mounted || !_controller.hasClients) return;
      final page = _controller.page ?? 0;
      if ((page - _page).abs() > 0.001) setState(() => _page = page);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return SizedBox(
      height: 208,
      child: PageView.builder(
        controller: _controller,
        padEnds: false,
        itemCount: widget.apps.length,
        itemBuilder: (context, i) {
          final app = widget.apps[i];
          final delta = (i - _page).clamp(-2.0, 2.0);
          final distance = delta.abs().clamp(0.0, 1.0);
          final matrix = Matrix4.identity()
            ..setEntry(3, 2, 0.0011)
            ..translateByDouble(0, reduceMotion ? 0 : distance * 12, 0, 1)
            ..rotateY(reduceMotion ? 0 : -delta * 0.38)
            ..rotateZ(reduceMotion ? 0 : delta * 0.035)
            ..scaleByDouble(1 - distance * 0.07, 1 - distance * 0.07, 1, 1);
          return Padding(
            padding: const EdgeInsets.only(right: 12, top: 4, bottom: 8),
            child: Transform(
              transform: matrix,
              alignment: Alignment.center,
              child: AnimatedKadakCard(
                tokens: widget.tokens,
                index: i,
                child: _StoreAppCard(
                  app: app,
                  tokens: widget.tokens,
                  crown: i == 0,
                  onTap: () => context.push('/app/${app.slug}'),
                  onDownload: () => widget.onDownload(app),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _StoreAppCard extends StatelessWidget {
  const _StoreAppCard({
    required this.app,
    required this.tokens,
    required this.onTap,
    required this.onDownload,
    this.crown = false,
  });
  final CatalogApp app;
  final KadakTokens tokens;
  final VoidCallback onTap;
  final VoidCallback onDownload;
  final bool crown;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: tokens.cardBorderRadius,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            color: tokens.cardColor,
            borderRadius: tokens.cardBorderRadius,
            border: Border.all(
              color: tokens.accent.withValues(alpha: 0.5),
              width: 1.2,
            ),
            boxShadow: tokens.shadow(),
          ),
          child: Column(
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  AppIcon(app: app, tokens: tokens, size: 58),
                  if (crown)
                    Positioned(
                      right: -14,
                      top: -10,
                      child: Icon(
                        Icons.workspace_premium,
                        size: 20,
                        color: tokens.warning,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 9),
              Text(
                app.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w900,
                  color: tokens.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                app.tag.isEmpty ? app.category : app.tag,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11, color: tokens.textSecondary),
              ),
              if (app.latestVersion != null) ...[
                const SizedBox(height: 5),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: tokens.surfaceRaised,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    'v${app.latestVersion}',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: tokens.textSecondary,
                    ),
                  ),
                ),
              ],
              const Spacer(),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: onDownload,
                  style: FilledButton.styleFrom(
                    backgroundColor: tokens.accent,
                    foregroundColor: tokens.onAccent,
                    padding: const EdgeInsets.symmetric(vertical: 9),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
                    ),
                    textStyle: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  icon: Icon(
                    app.pcOnly ? Icons.computer : Icons.download,
                    size: 16,
                  ),
                  label: Text(app.pcOnly ? 'PC Page' : 'Download'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TrendingBanner extends StatelessWidget {
  const _TrendingBanner({required this.tokens});
  final KadakTokens tokens;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 128,
      decoration: BoxDecoration(
        borderRadius: tokens.cardBorderRadius,
        border: Border.all(
          color: tokens.accent.withValues(alpha: 0.7),
          width: 1.4,
        ),
        boxShadow: tokens.shadow(strong: true),
        gradient: LinearGradient(
          colors: [
            tokens.surface,
            tokens.accentSecondary.withValues(alpha: 0.3),
          ],
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            left: 6,
            bottom: 0,
            top: 10,
            width: 104,
            child: Image.asset(
              KadakAssets.character(5),
              fit: BoxFit.cover,
              alignment: Alignment.topCenter,
              errorBuilder: (_, _, _) =>
                  Icon(Icons.android, size: 72, color: tokens.accent),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(118, 16, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Top Trending This Week',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: tokens.headingFontFamily,
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    color: tokens.textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Asal catalog signals se ranking',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, color: tokens.textSecondary),
                ),
                const Spacer(),
                FilledButton.icon(
                  onPressed: () => context.go('/explore'),
                  style: FilledButton.styleFrom(
                    backgroundColor: tokens.accent,
                    foregroundColor: tokens.onAccent,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
                    ),
                    textStyle: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  icon: const Text('Explore Trending'),
                  label: const Icon(Icons.arrow_forward, size: 17),
                ),
              ],
            ),
          ),
          Positioned(
            right: 14,
            top: 12,
            child: Icon(
              Icons.trending_up,
              size: 34,
              color: tokens.accent.withValues(alpha: 0.85),
            ),
          ),
        ],
      ),
    );
  }
}

class _TodaysAppCard extends StatelessWidget {
  const _TodaysAppCard({required this.app, required this.tokens});
  final CatalogApp app;
  final KadakTokens tokens;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => context.push('/app/${app.slug}'),
        borderRadius: tokens.cardBorderRadius,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: tokens.cardBorderRadius,
            border: Border.all(
              color: tokens.hardShadow
                  ? tokens.border
                  : tokens.accent.withValues(alpha: 0.5),
              width: tokens.borderWidth,
            ),
            boxShadow: tokens.shadow(strong: true),
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              Positioned.fill(
                child: Image.asset(
                  KadakAssets.memberCard,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => const SizedBox.expand(),
                ),
              ),
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.black.withValues(alpha: 0.72),
                        tokens.accentSecondary.withValues(alpha: 0.45),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(18),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.workspace_premium,
                                size: 19,
                                color: tokens.warning,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                "Today's App",
                                style: TextStyle(
                                  color: tokens.warning,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            app.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            app.tag.isEmpty ? app.category : app.tag,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.85),
                            ),
                          ),
                        ],
                      ),
                    ),
                    AppIcon(app: app, tokens: tokens, size: 72),
                    const SizedBox(width: 6),
                    const Icon(Icons.chevron_right, color: Colors.white),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
