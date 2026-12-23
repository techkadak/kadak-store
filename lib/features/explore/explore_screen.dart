import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../design_system/components/state_views.dart';
import '../../design_system/tokens/kadak_tokens.dart';
import '../../shared/models/catalog_app.dart';
import '../../shared/providers/app_providers.dart';
import '../../shared/widgets/badges/kadak_badges.dart';
import '../../shared/widgets/cards/kadak_cards.dart';
import '../../shared/widgets/inputs/kadak_search_bar.dart';

/// Explore — search, Daily Updates, podium, leaderboard, chart.
/// Ranking asal catalog signals se; methodology neeche saaf likhi hai.
class ExploreScreen extends ConsumerStatefulWidget {
  const ExploreScreen({super.key, this.searchMode = false});

  /// Search tab se aaya hai — heading Search, keyboard turant khulta hai.
  final bool searchMode;

  @override
  ConsumerState<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends ConsumerState<ExploreScreen> {
  final _search = TextEditingController();
  String _query = '';
  String? _category;
  String _platform = 'all';
  Map<String, int> _previousRanks = const {};
  bool _snapshotLoaded = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _loadSnapshot(Catalog catalog) async {
    if (_snapshotLoaded) return;
    _snapshotLoaded = true;
    final prefs = await ref.read(preferencesProvider.future);
    final today = DateTime.now().toIso8601String().substring(0, 10);
    final previous = prefs.rankingSnapshot;
    if (mounted) setState(() => _previousRanks = previous);
    if (prefs.rankingSnapshotDate != today) {
      final ranks = {
        for (final r in catalog.leaderboard(limit: 50)) r.app.slug: r.rank,
      };
      await prefs.setRankingSnapshot(ranks, today);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ref.watch(themeProvider);
    final catalogAsync = ref.watch(catalogProvider);
    return Scaffold(
      body: SafeArea(
        child: catalogAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => EmptyState(
            tokens: tokens,
            title: 'Catalog nahi aaya',
            message: 'Internet check karke dobara try karo.',
            actionLabel: 'Dobara try karo',
            onAction: () => ref.invalidate(catalogProvider),
          ),
          data: (catalog) {
            _loadSnapshot(catalog);
            final q = _query.trim().toLowerCase();
            final searching = q.isNotEmpty;
            bool platformOk(CatalogApp a) => switch (_platform) {
              'android' => a.isAndroid,
              'pc' => a.isPc,
              'games' => a.isGame,
              _ => true,
            };
            final results = catalog.apps.where((a) {
              if (!platformOk(a)) return false;
              if (!searching) return false;
              return a.name.toLowerCase().contains(q) ||
                  a.category.toLowerCase().contains(q) ||
                  a.tag.toLowerCase().contains(q) ||
                  (a.repo?.toLowerCase().contains(q) ?? false);
            }).toList();
            final board = catalog.leaderboard(
              category: _category,
              previousRanks: _previousRanks,
              limit: 10,
            );
            return ListView(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 28),
              children: [
                Text(
                  widget.searchMode ? 'Search' : 'Apps',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 14),
                KadakSearchBar(
                  controller: _search,
                  tokens: tokens,
                  autofocus: widget.searchMode,
                  onChanged: (v) => setState(() => _query = v),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  height: 42,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      for (final (id, label, icon) in const [
                        ('all', 'All', Icons.apps),
                        ('android', 'Android', Icons.android),
                        ('pc', 'PC', Icons.computer),
                        ('games', 'Games', Icons.sports_esports),
                      ]) ...[
                        ChoiceChip(
                          avatar: Icon(icon, size: 17),
                          label: Text(label),
                          selected: _platform == id,
                          onSelected: (_) => setState(() => _platform = id),
                        ),
                        const SizedBox(width: 8),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                if (!searching && _platform != 'all') ...[
                  KadakSectionHeader(
                    title: switch (_platform) {
                      'android' => 'Android Apps',
                      'pc' => 'PC Software',
                      _ => 'Games',
                    },
                    subtitle:
                        '${catalog.apps.where(platformOk).length} asal catalog se',
                    icon: Icons.filter_list,
                    tokens: tokens,
                  ),
                  const SizedBox(height: 12),
                  if (catalog.apps.where(platformOk).isEmpty)
                    EmptyState(
                      tokens: tokens,
                      title: 'Abhi ismein kuch nahi hai',
                      message:
                          'Catalog mein asal listing aate hi yahan dikhegi.',
                    )
                  else
                    for (final app
                        in catalog.apps.where(platformOk).take(12)) ...[
                      CompactAppCard(
                        app: app,
                        tokens: tokens,
                        isNew: catalog.isNewToday(app),
                        onTap: () => context.push('/app/${app.slug}'),
                      ),
                      const SizedBox(height: 10),
                    ],
                  const SizedBox(height: 14),
                ],
                if (searching) ...[
                  KadakSectionHeader(
                    title: 'Results',
                    subtitle: '${results.length} apps mile',
                    tokens: tokens,
                  ),
                  const SizedBox(height: 12),
                  if (results.isEmpty)
                    EmptyState(
                      tokens: tokens,
                      title: 'Kuch nahi mila',
                      message: 'Search saaf karke dobara dekho.',
                      actionLabel: 'Search saaf karo',
                      onAction: () {
                        _search.clear();
                        setState(() => _query = '');
                      },
                    )
                  else
                    for (final app in results) ...[
                      CompactAppCard(
                        app: app,
                        tokens: tokens,
                        isNew: catalog.isNewToday(app),
                        onTap: () => context.push('/app/${app.slug}'),
                      ),
                      const SizedBox(height: 10),
                    ],
                ] else ...[
                  KadakSectionHeader(
                    title: 'Daily Updates',
                    subtitle: 'Fresh apps, every day.',
                    icon: Icons.new_releases,
                    tokens: tokens,
                    onViewAll: () => context.push('/list/daily'),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 168,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: math.min(10, catalog.dailyUpdates.length),
                      separatorBuilder: (_, _) => const SizedBox(width: 12),
                      itemBuilder: (context, i) {
                        final app = catalog.dailyUpdates[i];
                        return SizedBox(
                          width: 230,
                          child: GlassCard(
                            tokens: tokens,
                            onTap: () => context.push('/app/${app.slug}'),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    if (catalog.isNewToday(app))
                                      NewTodayBadge(tokens: tokens)
                                    else
                                      KadakBadge(
                                        label: app.dateAdded,
                                        tokens: tokens,
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  app.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 16,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  app.tag.isEmpty ? app.description : app.tag,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: tokens.textSecondary,
                                    fontSize: 13,
                                  ),
                                ),
                                const Spacer(),
                                KadakBadge(label: app.category, tokens: tokens),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 24),
                  KadakSectionHeader(
                    title: 'Top Rankings',
                    subtitle: 'Podium aur Top 10 leaderboard',
                    icon: Icons.emoji_events,
                    tokens: tokens,
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 42,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        ChoiceChip(
                          label: const Text('Overall'),
                          selected: _category == null,
                          onSelected: (_) => setState(() => _category = null),
                        ),
                        for (final c in catalog.categories) ...[
                          const SizedBox(width: 8),
                          ChoiceChip(
                            label: Text(c),
                            selected: _category == c,
                            onSelected: (_) => setState(() => _category = c),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (board.length >= 3) _Podium(board: board, tokens: tokens),
                  const SizedBox(height: 14),
                  for (final ranked in board) ...[
                    GlassCard(
                      tokens: tokens,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      onTap: () => context.push('/app/${ranked.app.slug}'),
                      child: Row(
                        children: [
                          RankingBadge(rank: ranked.rank, tokens: tokens),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  ranked.app.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Text(
                                  '${ranked.app.category} • Score ${ranked.score.toStringAsFixed(0)}',
                                  style: TextStyle(
                                    color: tokens.textSecondary,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          RankMovementIndicator(
                            movement: ranked.movement,
                            isNewEntry: ranked.isNewEntry,
                            tokens: tokens,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                  const SizedBox(height: 14),
                  KadakSectionHeader(
                    title: 'Category Chart',
                    subtitle: 'Har category mein asal app count',
                    icon: Icons.bar_chart,
                    tokens: tokens,
                  ),
                  const SizedBox(height: 12),
                  GlassCard(
                    tokens: tokens,
                    child: _CategoryChart(
                      counts: catalog.categoryCounts,
                      tokens: tokens,
                    ),
                  ),
                  const SizedBox(height: 16),
                  GlassCard(
                    tokens: tokens,
                    child: Text(
                      'Ranking kaise banti hai: trending flag 35, direct '
                      'APK 25, naya app 25 (30 din mein ghata), guide/limit '
                      '15. Fake download ya rating nahi hai. Movement '
                      'pichhle din ke snapshot se aata hai; pehle din data '
                      'na ho toh movement nahi dikhta.',
                      style: TextStyle(color: tokens.textSecondary),
                    ),
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Podium extends StatelessWidget {
  const _Podium({required this.board, required this.tokens});
  final List<RankedApp> board;
  final KadakTokens tokens;

  @override
  Widget build(BuildContext context) {
    final order = [board[1], board[0], board[2]];
    final heights = [86.0, 112.0, 70.0];
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (var i = 0; i < 3; i++) ...[
          if (i > 0) const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                RankingBadge(rank: order[i].rank, tokens: tokens),
                const SizedBox(height: 8),
                Text(
                  order[i].app.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                Container(
                  height: heights[i],
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        tokens.accent.withValues(alpha: 0.75),
                        tokens.accentSecondary.withValues(alpha: 0.35),
                      ],
                    ),
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(16),
                    ),
                    border: Border.all(
                      color: tokens.accent.withValues(alpha: 0.6),
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    '#${order[i].rank}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _CategoryChart extends StatelessWidget {
  const _CategoryChart({required this.counts, required this.tokens});
  final Map<String, int> counts;
  final KadakTokens tokens;

  @override
  Widget build(BuildContext context) {
    final entries = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final top = entries.take(8).toList();
    if (top.isEmpty) {
      return Text(
        'Not enough data yet',
        style: TextStyle(color: tokens.textSecondary),
      );
    }
    final maxValue = top.first.value.toDouble();
    return Column(
      children: [
        for (final entry in top) ...[
          Row(
            children: [
              SizedBox(
                width: 118,
                child: Text(
                  entry.key,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12.5),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: entry.value / maxValue,
                    minHeight: 12,
                    backgroundColor: tokens.surfaceRaised,
                    color: tokens.accent,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                '${entry.value}',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ],
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

/// Tile/list screen — apps/games/mods/daily asal catalog filter se.
/// Mods mein mod/crack nahi, open-source customization apps hi aate hain.
class AppListScreen extends ConsumerWidget {
  const AppListScreen({super.key, required this.kind});
  final String kind;

  (String, String) get _title => switch (kind) {
    'games' => ('Games', 'Catalog ke asal game apps'),
    'mods' => (
      'Mods',
      'Mod/crack nahi — open-source customization apps hi hain',
    ),
    'daily' => ('Daily Updates', 'Fresh apps, every day.'),
    'pc' => ('PC Software', 'Official page se download hoga'),
    'collections' => ('Collections', 'Tumhare save kiye hue apps'),
    'tools' => ('Tools', 'Catalog ke asal tool apps'),
    'multimedia' => ('Multimedia', 'Catalog ke asal media apps'),
    'customization' => ('Customization', 'Catalog ke asal customization apps'),
    'productivity' => ('Productivity', 'Catalog ke asal productivity apps'),
    'security' => ('Security', 'Catalog ke asal security apps'),
    _ => ('Saare Apps', 'Asal catalog se'),
  };

  List<CatalogApp> _apps(Catalog catalog, Set<String> bookmarks) {
    bool has(CatalogApp a, List<String> words) {
      final hay = '${a.category} ${a.tag} ${a.name}'.toLowerCase();
      return words.any(hay.contains);
    }

    return switch (kind) {
      'games' =>
        catalog.apps
            .where((a) => has(a, ['game', 'gaming', 'emulator']))
            .toList(),
      'mods' =>
        catalog.apps
            .where(
              (a) => has(a, [
                'custom',
                'launcher',
                'theme',
                'icon',
                'wallpaper',
                'personalization',
              ]),
            )
            .toList(),
      'daily' => catalog.dailyUpdates,
      'pc' => catalog.pcApps,
      'collections' =>
        catalog.apps.where((a) => bookmarks.contains(a.slug)).toList(),
      'tools' =>
        catalog.apps
            .where((a) => has(a, ['tool', 'util', 'file', 'manager']))
            .toList(),
      'multimedia' =>
        catalog.apps
            .where(
              (a) => has(a, [
                'media',
                'video',
                'music',
                'photo',
                'camera',
                'player',
                'audio',
              ]),
            )
            .toList(),
      'customization' =>
        catalog.apps
            .where(
              (a) => has(a, [
                'custom',
                'launcher',
                'theme',
                'icon',
                'personalization',
              ]),
            )
            .toList(),
      'productivity' =>
        catalog.apps
            .where(
              (a) => has(a, [
                'productivity',
                'note',
                'task',
                'office',
                'document',
                'calendar',
              ]),
            )
            .toList(),
      'security' =>
        catalog.apps
            .where(
              (a) => has(a, [
                'security',
                'privacy',
                'vpn',
                'password',
                'authenticator',
              ]),
            )
            .toList(),
      _ => catalog.apps,
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = ref.watch(themeProvider);
    final catalogAsync = ref.watch(catalogProvider);
    final (title, subtitle) = _title;
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: catalogAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => EmptyState(
          tokens: tokens,
          title: 'Catalog nahi aaya',
          message: 'Internet check karke dobara try karo.',
          actionLabel: 'Dobara try karo',
          onAction: () => ref.invalidate(catalogProvider),
        ),
        data: (catalog) {
          final apps = _apps(catalog, ref.watch(bookmarksProvider));
          if (apps.isEmpty) {
            return EmptyState(
              tokens: tokens,
              title: 'Abhi ismein apps nahi hain',
              message:
                  'Catalog mein is category ke apps aate hi yahan dikhenge.',
            );
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
            children: [
              Text(
                '$subtitle • ${apps.length} apps',
                style: TextStyle(color: tokens.textSecondary),
              ),
              const SizedBox(height: 14),
              for (final app in apps) ...[
                CompactAppCard(
                  app: app,
                  tokens: tokens,
                  isNew: catalog.isNewToday(app),
                  onTap: () => context.push('/app/${app.slug}'),
                  onDownload: () async {
                    if (!app.hasDirectApk) {
                      context.push('/app/${app.slug}');
                      return;
                    }
                    ref.read(downloadManagerProvider).startApp(app);
                    if (context.mounted) context.go('/my-apps');
                  },
                ),
                const SizedBox(height: 10),
              ],
            ],
          );
        },
      ),
    );
  }
}
