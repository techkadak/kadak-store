import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/utilities/format.dart';
import '../../design_system/components/state_views.dart';
import '../../design_system/tokens/kadak_tokens.dart';
import '../../shared/providers/app_providers.dart';
import '../../shared/widgets/app_icon.dart';

class AppDetailsScreen extends ConsumerWidget {
  const AppDetailsScreen({super.key, required this.slug});

  final String slug;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = ref.watch(themeProvider);
    final catalogAsync = ref.watch(catalogProvider);
    final bookmarks = ref.watch(bookmarksProvider);
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('App Details')),
      body: catalogAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => EmptyState(
          tokens: tokens,
          title: 'Catalog nahi aaya',
          message: 'Internet check karke dobara try karo.',
        ),
        data: (catalog) {
          final matches = catalog.apps.where((a) => a.slug == slug);
          if (matches.isEmpty) {
            return EmptyState(
              tokens: tokens,
              title: 'App nahi mila',
              message: 'Ye app catalog mein nahi hai.',
            );
          }
          final app = matches.first;
          final saved = bookmarks.contains(app.slug);
          return ListView(
            padding: const EdgeInsets.all(KadakSpacing.screenInset),
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppIcon(app: app, tokens: tokens, size: 80),
                  const SizedBox(width: KadakSpacing.lg),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(app.name, style: text.headlineSmall),
                        Text(app.category, style: text.bodyMedium),
                        if (app.latestVersion != null)
                          Text(
                            'Version ${app.latestVersion}',
                            style: text.bodySmall,
                          ),
                        if (app.repo != null)
                          Text(app.repo!, style: text.bodySmall),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: Icon(saved ? Icons.bookmark : Icons.bookmark_border),
                    onPressed: () =>
                        ref.read(bookmarksProvider.notifier).toggle(app.slug),
                  ),
                ],
              ),
              const SizedBox(height: KadakSpacing.xl),
              FilledButton.icon(
                onPressed: () async {
                  if (app.hasDirectApk) {
                    await ref.read(downloadManagerProvider).startApp(app);
                    if (context.mounted) context.go('/my-apps');
                  } else {
                    await launchUrl(
                      Uri.parse(app.downloadUrl),
                      mode: LaunchMode.externalApplication,
                    );
                  }
                },
                icon: const Icon(Icons.download),
                label: Text(
                  app.hasDirectApk
                      ? 'Download APK • ${formatBytes(app.apkSizeBytes)}'
                      : 'Official Page se Download',
                ),
              ),
              const SizedBox(height: KadakSpacing.xl),
              Text('About', style: text.titleLarge),
              const SizedBox(height: KadakSpacing.sm),
              Text(app.description, style: text.bodyLarge),
              if (app.limit.isNotEmpty) ...[
                const SizedBox(height: KadakSpacing.xl),
                Text('Sach Limit', style: text.titleLarge),
                const SizedBox(height: KadakSpacing.sm),
                Text(app.limit, style: text.bodyLarge),
              ],
              if (app.guide.isNotEmpty) ...[
                const SizedBox(height: KadakSpacing.xl),
                Text('Kaise Use Karein', style: text.titleLarge),
                const SizedBox(height: KadakSpacing.sm),
                for (var i = 0; i < app.guide.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: KadakSpacing.sm),
                    child: Text(
                      '${i + 1}. ${app.guide[i]}',
                      style: text.bodyLarge,
                    ),
                  ),
              ],
              const SizedBox(height: KadakSpacing.xl),
              Text('Source / Credits', style: text.titleLarge),
              const SizedBox(height: KadakSpacing.sm),
              Text(
                'Ye app uske asal developer ka hai. Kadak Store sirf '
                'official source se jodta hai — koi fake rating ya count nahi.',
                style: text.bodyMedium,
              ),
              const SizedBox(height: KadakSpacing.md),
              OutlinedButton.icon(
                onPressed: () => launchUrl(
                  Uri.parse(app.link),
                  mode: LaunchMode.externalApplication,
                ),
                icon: const Icon(Icons.open_in_new),
                label: const Text('Official Source Kholo'),
              ),
            ],
          );
        },
      ),
    );
  }
}
