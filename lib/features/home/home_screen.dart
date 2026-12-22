import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../design_system/components/app_card.dart';
import '../../design_system/components/state_views.dart';
import '../../design_system/tokens/kadak_tokens.dart';
import '../../shared/models/catalog_app.dart';
import '../../shared/providers/app_providers.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final _searchController = TextEditingController();
  String _query = '';
  String? _category;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<CatalogApp> _filter(List<CatalogApp> apps) {
    final q = _query.trim().toLowerCase();
    return apps.where((a) {
      if (_category != null && a.category != _category) return false;
      if (q.isEmpty) return true;
      return a.name.toLowerCase().contains(q) ||
          a.category.toLowerCase().contains(q) ||
          a.tag.toLowerCase().contains(q) ||
          (a.repo?.toLowerCase().contains(q) ?? false);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ref.watch(themeProvider);
    final catalogAsync = ref.watch(catalogProvider);
    final text = Theme.of(context).textTheme;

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
          data: (catalog) {
            final apps = _filter(catalog.apps);
            final pick = catalog.todaysPick;
            final searching = _query.isNotEmpty || _category != null;
            return RefreshIndicator(
              onRefresh: () async => ref.invalidate(catalogProvider),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  KadakSpacing.screenInset,
                  KadakSpacing.lg,
                  KadakSpacing.screenInset,
                  KadakSpacing.xxl,
                ),
                children: [
                  Text('Kadak Store', style: text.displaySmall),
                  Text('Tech Kadak • Rohit Saini', style: text.bodyMedium),
                  const SizedBox(height: KadakSpacing.lg),
                  TextField(
                    controller: _searchController,
                    onChanged: (v) => setState(() => _query = v),
                    decoration: InputDecoration(
                      hintText: 'App ya category search karo',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _query.isEmpty
                          ? null
                          : IconButton(
                              icon: const Icon(Icons.close, size: 20),
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _query = '');
                              },
                            ),
                    ),
                  ),
                  const SizedBox(height: KadakSpacing.md),
                  SizedBox(
                    height: 40,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        ChoiceChip(
                          label: const Text('All Apps'),
                          selected: _category == null,
                          onSelected: (_) => setState(() => _category = null),
                        ),
                        for (final c in catalog.categories) ...[
                          const SizedBox(width: KadakSpacing.sm),
                          ChoiceChip(
                            label: Text(c),
                            selected: _category == c,
                            onSelected: (_) => setState(() => _category = c),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (!searching && pick != null) ...[
                    const SizedBox(height: KadakSpacing.xl),
                    SectionHeader(
                      title: "Today's Pick",
                      subtitle: 'Roz catalog se ek chuna hua app',
                      tokens: tokens,
                    ),
                    const SizedBox(height: KadakSpacing.md),
                    AppCard(
                      app: pick,
                      tokens: tokens,
                      crown: true,
                      onTap: () => context.push('/app/${pick.slug}'),
                    ),
                  ],
                  const SizedBox(height: KadakSpacing.xl),
                  SectionHeader(
                    title: searching ? 'Results' : 'Saare Apps',
                    subtitle: '${apps.length} apps • asal catalog se',
                    tokens: tokens,
                  ),
                  const SizedBox(height: KadakSpacing.md),
                  if (apps.isEmpty)
                    EmptyState(
                      tokens: tokens,
                      title: 'Kuch nahi mila',
                      message: 'Search saaf karke dobara dekho.',
                      actionLabel: 'Search saaf karo',
                      onAction: () {
                        _searchController.clear();
                        setState(() {
                          _query = '';
                          _category = null;
                        });
                      },
                    )
                  else
                    for (final app in apps) ...[
                      AppCard(
                        app: app,
                        tokens: tokens,
                        onTap: () => context.push('/app/${app.slug}'),
                      ),
                      const SizedBox(height: KadakSpacing.md),
                    ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
