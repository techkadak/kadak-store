import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../design_system/components/app_card.dart';
import '../../design_system/components/state_views.dart';
import '../../design_system/tokens/kadak_tokens.dart';
import '../../shared/providers/app_providers.dart';

class CategoriesScreen extends ConsumerWidget {
  const CategoriesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = ref.watch(themeProvider);
    final catalogAsync = ref.watch(catalogProvider);
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Categories')),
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
          data: (catalog) => ListView(
            padding: const EdgeInsets.all(KadakSpacing.screenInset),
            children: [
              Text('Categories', style: text.headlineSmall),
              const SizedBox(height: KadakSpacing.lg),
              for (final category in catalog.categories) ...[
                SectionHeader(
                  title: category,
                  subtitle:
                      '${catalog.apps.where((a) => a.category == category).length} apps',
                  tokens: tokens,
                ),
                const SizedBox(height: KadakSpacing.md),
                for (final app
                    in catalog.apps
                        .where((a) => a.category == category)
                        .take(3)) ...[
                  AppCard(
                    app: app,
                    tokens: tokens,
                    onTap: () => context.push('/app/${app.slug}'),
                  ),
                  const SizedBox(height: KadakSpacing.md),
                ],
                const SizedBox(height: KadakSpacing.lg),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
