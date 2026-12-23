import 'dart:async';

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
import '../../shared/widgets/badges/kadak_badges.dart';
import '../../shared/widgets/cards/kadak_cards.dart';
import '../../shared/widgets/dialogs/kadak_dialogs.dart';
import '../onboarding/onboarding_screens.dart';

/// Home — pink reference structure: header, hero carousel, tiles,
/// Today's App, Daily Updates, New Apps Today, Top 3, saare apps.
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
    if (!app.hasDirectApk) {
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
          loading: () => const Center(child: CircularProgressIndicator()),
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
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 28),
      children: [
        _Header(tokens: tokens),
        const SizedBox(height: 18),
        _HeroCarousel(apps: heroApps, tokens: tokens),
        const SizedBox(height: 18),
        _Tiles(tokens: tokens),
        if (pick != null) ...[
          const SizedBox(height: 22),
          _TodaysAppCard(app: pick, tokens: tokens),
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
    final text = Theme.of(context).textTheme;
    final downloads = ref.watch(downloadManagerProvider);
    final active = downloads.tasks
        .where((t) => t.status.name == 'downloading')
        .length;
    return Row(
      children: [
        const KadakLogo(size: 48),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Kadak Store',
                maxLines: 1,
                style: text.titleLarge?.copyWith(fontWeight: FontWeight.w900),
              ),
              Text('by Tech Kadak', maxLines: 1, style: text.bodySmall),
            ],
          ),
        ),
        Stack(
          clipBehavior: Clip.none,
          children: [
            IconButton(
              icon: const Icon(Icons.notifications_none),
              tooltip: 'Updates',
              onPressed: () => context.push('/updates'),
            ),
            if (active > 0)
              Positioned(
                right: 6,
                top: 6,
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
        ),
        IconButton(
          icon: const Icon(Icons.search),
          tooltip: 'Search',
          onPressed: () => context.go('/explore'),
        ),
      ],
    );
  }
}

class _HeroCarousel extends StatefulWidget {
  const _HeroCarousel({required this.apps, required this.tokens});
  final List<CatalogApp> apps;
  final KadakTokens tokens;

  @override
  State<_HeroCarousel> createState() => _HeroCarouselState();
}

class _HeroCarouselState extends State<_HeroCarousel> {
  final _controller = PageController();
  Timer? _timer;
  int _page = 0;

  @override
  void initState() {
    super.initState();
    if (widget.apps.length > 1) {
      _timer = Timer.periodic(const Duration(seconds: 5), (_) {
        if (!mounted) return;
        final next = (_page + 1) % widget.apps.length;
        _controller.animateToPage(
          next,
          duration: const Duration(milliseconds: 450),
          curve: Curves.easeInOutCubic,
        );
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = widget.tokens;
    if (widget.apps.isEmpty) return const SizedBox.shrink();
    return Column(
      children: [
        SizedBox(
          height: tokens.heroHeight,
          child: PageView.builder(
            controller: _controller,
            itemCount: widget.apps.length,
            onPageChanged: (i) => setState(() => _page = i),
            itemBuilder: (context, i) {
              final app = widget.apps[i];
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Material(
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
                              : tokens.accent.withValues(alpha: 0.55),
                          width: tokens.borderWidth,
                        ),
                        boxShadow: tokens.shadow(strong: true),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Image.asset(
                            const [
                              KadakAssets.hero,
                              KadakAssets.animeBackground,
                              KadakAssets.liquidGlass,
                            ][i % 3],
                            fit: BoxFit.cover,
                            alignment: Alignment.topCenter,
                            errorBuilder: (_, _, _) => const SizedBox.expand(),
                          ),
                          DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.black.withValues(alpha: 0.25),
                                  const Color(
                                    0xFF2A0A1E,
                                  ).withValues(alpha: 0.72),
                                  tokens.background.withValues(alpha: 0.94),
                                ],
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    AppIcon(app: app, tokens: tokens, size: 52),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        app.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 17,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                    if (app.trending)
                                      KadakBadge(
                                        label: 'TRENDING',
                                        tokens: tokens,
                                        filled: true,
                                      ),
                                  ],
                                ),
                                const Spacer(),
                                Text(
                                  'Daily Best\nAndroid Apps',
                                  style: TextStyle(
                                    fontFamily: tokens.headingFontFamily,
                                    color: Colors.white,
                                    fontSize: 31,
                                    height: 1.08,
                                    fontWeight: tokens.headingWeight,
                                    letterSpacing: tokens.headingLetterSpacing,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Discover · Download · Explore',
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.82),
                                    fontSize: 14,
                                  ),
                                ),
                              ],
                            ),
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
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < widget.apps.length; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: i == _page ? 22 : 7,
                height: 7,
                decoration: BoxDecoration(
                  color: i == _page ? tokens.accent : tokens.border,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _Tiles extends StatelessWidget {
  const _Tiles({required this.tokens});
  final KadakTokens tokens;

  @override
  Widget build(BuildContext context) {
    final tiles = <(IconData, String, String)>[
      (Icons.grid_view, 'Apps', '/list/apps'),
      (Icons.sports_esports, 'Games', '/list/games'),
      (Icons.system_update, 'Updates', '/updates'),
      (Icons.layers, 'Themes', '/themes'),
      (Icons.extension, 'Mods', '/list/mods'),
    ];
    return Row(
      children: [
        for (var i = 0; i < tiles.length; i++) ...[
          if (i > 0) const SizedBox(width: 9),
          Expanded(
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => context.push(tiles[i].$3),
                borderRadius: tokens.cardBorderRadius,
                child: Container(
                  height: 80,
                  decoration: BoxDecoration(
                    color: tokens.surface,
                    borderRadius: tokens.cardBorderRadius,
                    border: Border.all(
                      color: i == 0
                          ? tokens.accent.withValues(alpha: 0.8)
                          : tokens.border,
                    ),
                    boxShadow: i == 0
                        ? [
                            BoxShadow(
                              color: tokens.accent.withValues(alpha: 0.25),
                              blurRadius: 16,
                            ),
                          ]
                        : null,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        tiles[i].$1,
                        size: 25,
                        color: i == 0 ? tokens.accent : tokens.textPrimary,
                      ),
                      const SizedBox(height: 6),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          tiles[i].$2,
                          maxLines: 1,
                          softWrap: false,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: i == 0 ? tokens.accent : tokens.textPrimary,
                          ),
                        ),
                      ),
                    ],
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
