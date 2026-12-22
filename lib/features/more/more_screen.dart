import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/configuration/app_config.dart';
import '../../design_system/components/app_card.dart';
import '../../design_system/components/state_views.dart';
import '../../design_system/themes/kadak_themes.dart';
import '../../design_system/tokens/kadak_tokens.dart';
import '../../design_system/typography/kadak_typography.dart';
import '../../shared/providers/app_providers.dart';

class MoreScreen extends ConsumerWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = ref.watch(themeProvider);
    final font = ref.watch(fontProvider);
    final bookmarks = ref.watch(bookmarksProvider);
    final catalogAsync = ref.watch(catalogProvider);
    final text = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(KadakSpacing.screenInset),
          children: [
            Text('More', style: text.headlineSmall),
            const SizedBox(height: KadakSpacing.xl),
            SectionHeader(title: 'Appearance', tokens: tokens),
            const SizedBox(height: KadakSpacing.md),
            Text('Theme', style: text.titleMedium),
            const SizedBox(height: KadakSpacing.sm),
            Wrap(
              spacing: KadakSpacing.sm,
              runSpacing: KadakSpacing.sm,
              children: [
                for (final theme in KadakThemes.all)
                  ChoiceChip(
                    label: Text(theme.name),
                    selected: theme.id == tokens.id,
                    onSelected: (_) =>
                        ref.read(themeProvider.notifier).select(theme),
                  ),
              ],
            ),
            const SizedBox(height: KadakSpacing.lg),
            Text('Font', style: text.titleMedium),
            const SizedBox(height: KadakSpacing.sm),
            Wrap(
              spacing: KadakSpacing.sm,
              runSpacing: KadakSpacing.sm,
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
            const SizedBox(height: KadakSpacing.xl),
            SectionHeader(title: 'Saved Apps', tokens: tokens),
            const SizedBox(height: KadakSpacing.md),
            catalogAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, __) =>
                  Text('Catalog nahi aaya.', style: text.bodyMedium),
              data: (catalog) {
                final saved = catalog.apps.where(
                  (a) => bookmarks.contains(a.slug),
                );
                if (saved.isEmpty) {
                  return Text(
                    'Abhi koi app save nahi hai. App kholkar bookmark dabao.',
                    style: text.bodyMedium,
                  );
                }
                return Column(
                  children: [
                    for (final app in saved) ...[
                      AppCard(
                        app: app,
                        tokens: tokens,
                        onTap: () => context.push('/app/${app.slug}'),
                      ),
                      const SizedBox(height: KadakSpacing.md),
                    ],
                  ],
                );
              },
            ),
            const SizedBox(height: KadakSpacing.xl),
            SectionHeader(title: 'About', tokens: tokens),
            const SizedBox(height: KadakSpacing.md),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(KadakSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Kadak Store', style: text.titleLarge),
                    Text('By Tech Kadak', style: text.bodyMedium),
                    const SizedBox(height: KadakSpacing.sm),
                    Text(
                      'Founder & Developer: Rohit Saini',
                      style: text.bodyLarge,
                    ),
                    Text('Version 4.1.0', style: text.bodySmall),
                    const SizedBox(height: KadakSpacing.md),
                    Wrap(
                      spacing: KadakSpacing.sm,
                      children: [
                        ActionChip(
                          label: const Text('Website'),
                          onPressed: () => launchUrl(
                            Uri.parse(AppConfig.websiteUrl),
                            mode: LaunchMode.externalApplication,
                          ),
                        ),
                        ActionChip(
                          label: const Text('Instagram'),
                          onPressed: () => launchUrl(
                            Uri.parse(AppConfig.instagramUrl),
                            mode: LaunchMode.externalApplication,
                          ),
                        ),
                        ActionChip(
                          label: const Text('YouTube'),
                          onPressed: () => launchUrl(
                            Uri.parse(AppConfig.youtubeUrl),
                            mode: LaunchMode.externalApplication,
                          ),
                        ),
                        ActionChip(
                          label: const Text('Telegram'),
                          onPressed: () => launchUrl(
                            Uri.parse(AppConfig.telegramUrl),
                            mode: LaunchMode.externalApplication,
                          ),
                        ),
                        ActionChip(
                          label: const Text('GitHub'),
                          onPressed: () => launchUrl(
                            Uri.parse(AppConfig.githubUrl),
                            mode: LaunchMode.externalApplication,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
