import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/configuration/app_config.dart';
import '../../design_system/components/state_views.dart';
import '../../design_system/tokens/kadak_tokens.dart';
import '../../shared/models/catalog_app.dart';
import '../../shared/providers/app_providers.dart';
import '../../shared/widgets/app_icon.dart';
import '../../shared/widgets/cards/card_animation.dart';
import '../../shared/widgets/cards/kadak_cards.dart';
import '../../shared/widgets/effects/kadak_effects.dart';
import '../onboarding/onboarding_screens.dart';

/// Home — Today reference: Kadak Store header, Today heading, Rauba
/// Bhai banner carousel, search/ticker, New & Updated Get cards,
/// Collection banner, Browse by Categories, phir asal sections.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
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
    final todaysApps = newToday.isNotEmpty
        ? newToday
        : catalog.dailyUpdates.take(8).toList();
    final newAndUpdated = catalog.dailyUpdates.take(8).toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 28),
      children: [
        _Header(tokens: tokens),
        const SizedBox(height: 10),
        _TodayHeading(tokens: tokens),
        const SizedBox(height: 16),
        AnimatedKadakCard(
          tokens: tokens,
          child: _RaubaBhaiBannerCarousel(tokens: tokens),
        ),
        const SizedBox(height: 16),
        _SearchPill(tokens: tokens),
        const SizedBox(height: 12),
        _Ticker(
          tokens: tokens,
          label: newToday.isNotEmpty ? 'New Apps Today:' : 'Latest Apps:',
          apps: todaysApps.take(6).toList(),
        ),
        const SizedBox(height: 24),
        _ReferenceSectionHeader(
          title: 'New & Updated Apps',
          tokens: tokens,
          onSeeAll: () => context.push('/list/daily'),
        ),
        const SizedBox(height: 12),
        _GetAppsRow(
          apps: newAndUpdated,
          tokens: tokens,
          onDownload: onDownload,
        ),
        const SizedBox(height: 22),
        _CollectionBanner(catalog: catalog, tokens: tokens),
        const SizedBox(height: 24),
        _ReferenceSectionHeader(
          title: 'Browse by Categories',
          tokens: tokens,
          onSeeAll: () => context.push('/categories'),
        ),
        const SizedBox(height: 12),
        _BrowseCategories(catalog: catalog, tokens: tokens),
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
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: tokens.cardColor,
                  border: Border.all(
                    color: tokens.accent.withValues(alpha: 0.65),
                    width: 1.3,
                  ),
                ),
                child: Icon(icon, size: 20, color: tokens.accent),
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
        const KadakLogo(size: 38),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            'Kadak Store',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: tokens.headingFontFamily,
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: tokens.textPrimary,
            ),
          ),
        ),
        circleButton(
          Icons.card_giftcard,
          'Themes',
          () => context.push('/themes'),
        ),
        const SizedBox(width: 8),
        circleButton(
          Icons.notifications_none,
          'Updates',
          () => context.push('/updates'),
          dot: active > 0,
        ),
        const SizedBox(width: 8),
        Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => context.push('/settings'),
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

class _TodayHeading extends StatelessWidget {
  const _TodayHeading({required this.tokens});
  final KadakTokens tokens;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Today',
          style: TextStyle(
            fontFamily: tokens.headingFontFamily,
            fontSize: 42,
            height: 1.05,
            fontWeight: FontWeight.w900,
            color: tokens.textPrimary,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          'Hi Rohit 👋 • Discover new, useful & powerful apps',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 13, color: tokens.textSecondary),
        ),
      ],
    );
  }
}

/// Rohit ke 5 Rauba Bhai banners — upload order, artwork unchanged.
/// 5 second auto-slide, swipe/touch par pause (15 second baad resume),
/// tappable indicators image ke bahar neeche. Width 100%, height 16:9
/// (standard phone par ~190-220, max 240, chhote phone par proportional
/// kam), orientation par LayoutBuilder se recalculate. BoxFit.contain:
/// mascot face/body/branding crop nahi hota.
class _RaubaBhaiBannerCarousel extends StatefulWidget {
  const _RaubaBhaiBannerCarousel({required this.tokens});
  final KadakTokens tokens;

  @override
  State<_RaubaBhaiBannerCarousel> createState() =>
      _RaubaBhaiBannerCarouselState();
}

class _RaubaBhaiBannerCarouselState extends State<_RaubaBhaiBannerCarousel> {
  final _controller = PageController();
  Timer? _autoTimer;
  Timer? _resumeTimer;
  int _page = 0;
  bool _paused = false;

  @override
  void initState() {
    super.initState();
    _startAuto();
  }

  void _startAuto() {
    _autoTimer?.cancel();
    _autoTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted || _paused || !_controller.hasClients) return;
      if (MediaQuery.disableAnimationsOf(context)) return;
      final next = (_page + 1) % KadakAssets.raubaBhaiBanners.length;
      _controller.animateToPage(
        next,
        duration: const Duration(milliseconds: 550),
        curve: Curves.easeInOutCubic,
      );
    });
  }

  void _pauseForSwipe() {
    _paused = true;
    _resumeTimer?.cancel();
    _resumeTimer = Timer(const Duration(seconds: 15), () {
      if (mounted) setState(() => _paused = false);
    });
  }

  @override
  void dispose() {
    _autoTimer?.cancel();
    _resumeTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = widget.tokens;
    return Column(
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            // 16:9 height, max 240 — chhota phone = proportional kam,
            // orientation badle toh LayoutBuilder dobara calculate karta hai.
            final bannerHeight = (constraints.maxWidth * 9 / 16)
                .clamp(0.0, 240.0)
                .toDouble();
            return Container(
              height: bannerHeight,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: tokens.accent.withValues(alpha: 0.8),
                  width: 1.6,
                ),
                boxShadow: tokens.shadow(strong: true),
                color: Colors.black,
              ),
              clipBehavior: Clip.antiAlias,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: NotificationListener<ScrollNotification>(
                  onNotification: (n) {
                    if (n is ScrollStartNotification && n.dragDetails != null) {
                      _pauseForSwipe();
                    }
                    return false;
                  },
                  child: PageView.builder(
                    controller: _controller,
                    itemCount: KadakAssets.raubaBhaiBanners.length,
                    onPageChanged: (i) => setState(() => _page = i),
                    itemBuilder: (_, i) => Semantics(
                      image: true,
                      label:
                          'Rauba Bhai banner ${i + 1} of '
                          '${KadakAssets.raubaBhaiBanners.length}',
                      child: Image.asset(
                        KadakAssets.raubaBhaiBanners[i],
                        fit: BoxFit.contain,
                        alignment: Alignment.center,
                        errorBuilder: (_, _, _) => Container(
                          color: tokens.surface,
                          alignment: Alignment.center,
                          child: Icon(
                            Icons.image_not_supported_outlined,
                            color: tokens.textMuted,
                            size: 36,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < KadakAssets.raubaBhaiBanners.length; i++)
              Semantics(
                button: true,
                selected: i == _page,
                label: 'Banner ${i + 1}',
                child: InkWell(
                  onTap: () {
                    _pauseForSwipe();
                    _controller.animateToPage(
                      i,
                      duration: const Duration(milliseconds: 400),
                      curve: Curves.easeOutCubic,
                    );
                  },
                  borderRadius: BorderRadius.circular(999),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 260),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: i == _page ? 22 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: i == _page
                          ? tokens.accent
                          : tokens.textMuted.withValues(alpha: 0.55),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _ReferenceSectionHeader extends StatelessWidget {
  const _ReferenceSectionHeader({
    required this.title,
    required this.tokens,
    required this.onSeeAll,
  });
  final String title;
  final KadakTokens tokens;
  final VoidCallback onSeeAll;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: tokens.headingFontFamily,
              fontSize: 23,
              fontWeight: FontWeight.w900,
              color: tokens.textPrimary,
            ),
          ),
        ),
        TextButton.icon(
          onPressed: onSeeAll,
          style: TextButton.styleFrom(foregroundColor: tokens.textPrimary),
          icon: const Text(
            'See All',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          label: const Icon(Icons.chevron_right, size: 20),
        ),
      ],
    );
  }
}

class _GetAppsRow extends StatelessWidget {
  const _GetAppsRow({
    required this.apps,
    required this.tokens,
    required this.onDownload,
  });
  final List<CatalogApp> apps;
  final KadakTokens tokens;
  final Future<void> Function(CatalogApp) onDownload;

  @override
  Widget build(BuildContext context) {
    if (apps.isEmpty) {
      return GlassCard(
        tokens: tokens,
        child: Text(
          'Catalog mein abhi apps nahi hain.',
          style: TextStyle(color: tokens.textSecondary),
        ),
      );
    }
    return SizedBox(
      height: 196,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: apps.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (context, i) => SizedBox(
          width: 134,
          child: AnimatedKadakCard(
            tokens: tokens,
            index: i,
            child: _StoreAppCard(
              app: apps[i],
              tokens: tokens,
              onTap: () => context.push('/app/${apps[i].slug}'),
              onDownload: () => onDownload(apps[i]),
            ),
          ),
        ),
      ),
    );
  }
}

int _keywordCount(Catalog catalog, List<String> words) =>
    catalog.apps.where((a) {
      final hay = '${a.category} ${a.tag} ${a.name}'.toLowerCase();
      return words.any(hay.contains);
    }).length;

class _CollectionBanner extends StatelessWidget {
  const _CollectionBanner({required this.catalog, required this.tokens});
  final Catalog catalog;
  final KadakTokens tokens;

  @override
  Widget build(BuildContext context) {
    final count = _keywordCount(catalog, const [
      'productivity',
      'note',
      'task',
      'office',
      'document',
      'calendar',
    ]);
    if (count == 0) return const SizedBox.shrink();
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => context.push('/list/productivity'),
        borderRadius: BorderRadius.circular(26),
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 18, 16, 18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(26),
            border: Border.all(
              color: tokens.accent.withValues(alpha: 0.75),
              width: 1.5,
            ),
            boxShadow: tokens.shadow(strong: true),
            gradient: LinearGradient(
              colors: [
                tokens.backgroundElevated,
                tokens.accentSecondary.withValues(alpha: 0.38),
                tokens.accent.withValues(alpha: 0.28),
              ],
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'COLLECTION',
                      style: TextStyle(
                        fontSize: 12,
                        letterSpacing: 1.6,
                        fontWeight: FontWeight.w900,
                        color: tokens.accent,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'Productivity Boosters',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: tokens.headingFontFamily,
                        fontSize: 23,
                        fontWeight: FontWeight.w900,
                        color: tokens.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$count asal apps • daily kaam aasan karne ke liye',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        color: tokens.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.workspace_premium, size: 58, color: tokens.warning),
              const SizedBox(width: 8),
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: tokens.cardColor,
                  border: Border.all(color: tokens.border),
                ),
                child: Icon(Icons.chevron_right, color: tokens.textPrimary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BrowseCategories extends StatelessWidget {
  const _BrowseCategories({required this.catalog, required this.tokens});
  final Catalog catalog;
  final KadakTokens tokens;

  @override
  Widget build(BuildContext context) {
    final tiles = <(IconData, String, int, Color, VoidCallback)>[
      (
        Icons.apps,
        'Apps',
        catalog.androidApps.length,
        const Color(0xFF0E5A78),
        () => context.push('/list/apps'),
      ),
      (
        Icons.sports_esports,
        'Games',
        catalog.gameApps.length,
        const Color(0xFF4B2478),
        () => context.go('/games'),
      ),
      (
        Icons.build,
        'Tools',
        _keywordCount(catalog, const ['tool', 'util', 'file', 'manager']),
        const Color(0xFF14532D),
        () => context.push('/list/tools'),
      ),
      (
        Icons.play_circle_fill,
        'Multimedia',
        _keywordCount(catalog, const [
          'media',
          'video',
          'music',
          'photo',
          'camera',
          'player',
          'audio',
        ]),
        const Color(0xFF7A1738),
        () => context.push('/list/multimedia'),
      ),
      (
        Icons.brush,
        'Customization',
        _keywordCount(catalog, const [
          'custom',
          'launcher',
          'theme',
          'icon',
          'personalization',
        ]),
        const Color(0xFF7A4A08),
        () => context.push('/list/customization'),
      ),
      (
        Icons.layers,
        'Productivity',
        _keywordCount(catalog, const [
          'productivity',
          'note',
          'task',
          'office',
          'document',
          'calendar',
        ]),
        const Color(0xFF0F5C5C),
        () => context.push('/list/productivity'),
      ),
      (
        Icons.shield,
        'Security',
        _keywordCount(catalog, const [
          'security',
          'privacy',
          'vpn',
          'password',
          'authenticator',
        ]),
        const Color(0xFF173F7A),
        () => context.push('/list/security'),
      ),
      (
        Icons.more_horiz,
        'More',
        catalog.categories.length,
        tokens.surfaceRaised,
        () => context.push('/categories'),
      ),
    ];
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: tiles.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 2.35,
      ),
      itemBuilder: (context, i) {
        final tile = tiles[i];
        return AnimatedKadakCard(
          tokens: tokens,
          index: i,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: tile.$5,
              borderRadius: BorderRadius.circular(20),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: tile.$4.withValues(alpha: 0.9),
                    width: 1.3,
                  ),
                  gradient: LinearGradient(
                    colors: [
                      tile.$4.withValues(alpha: 0.88),
                      tokens.backgroundElevated.withValues(alpha: 0.92),
                    ],
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                  ),
                  boxShadow: tokens.shadow(),
                ),
                child: Row(
                  children: [
                    Icon(tile.$1, size: 30, color: Colors.white),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              tile.$2,
                              maxLines: 1,
                              softWrap: false,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          Text(
                            tile.$2 == 'More'
                                ? '${tile.$3} categories'
                                : '${tile.$3} apps',
                            maxLines: 1,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.78),
                              fontSize: 11.5,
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
        onTap: () => context.go('/search'),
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

class _StoreAppCard extends StatelessWidget {
  const _StoreAppCard({
    required this.app,
    required this.tokens,
    required this.onTap,
    required this.onDownload,
  });
  final CatalogApp app;
  final KadakTokens tokens;
  final VoidCallback onTap;
  final VoidCallback onDownload;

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
              AppIcon(app: app, tokens: tokens, size: 62),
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
                child: FilledButton(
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
                  child: Text(app.pcOnly ? 'PC Page' : 'Get'),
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
