import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/utilities/format.dart';
import '../../design_system/components/state_views.dart';
import '../../design_system/tokens/kadak_tokens.dart';
import '../../shared/models/catalog_app.dart';
import '../../shared/providers/app_providers.dart';
import '../../shared/widgets/buttons/kadak_buttons.dart';
import '../../shared/widgets/cards/kadak_cards.dart';
import 'download_experience.dart';
import 'download_manager.dart';
import 'install_flow.dart';
import 'installed_apps.dart';
import '../../shared/widgets/motion/kadak_motion.dart';
import 'update_popup.dart';
import 'update_service.dart';

/// My Apps — downloads (asal progress, pause/resume/cancel/retry/install),
/// saved apps, Update Center ka rasta.
class MyAppsScreen extends ConsumerWidget {
  const MyAppsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = ref.watch(themeProvider);
    final manager = ref.watch(downloadManagerProvider);
    final bookmarks = ref.watch(bookmarksProvider);
    final catalogAsync = ref.watch(catalogProvider);
    return Scaffold(
      body: SafeArea(
        child: KadakRefresh(
          tokens: tokens,
          onRefresh: () async {
            await ref.read(installedAppsProvider.notifier).refreshKnown();
            ref.invalidate(catalogProvider);
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 28),
            children: [
              Text(
                'My Apps',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 18),
              GlassCard(
                tokens: tokens,
                onTap: () => context.push('/updates'),
                child: Row(
                  children: [
                    Icon(Icons.system_update, color: tokens.accent, size: 28),
                    const SizedBox(width: 14),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Update Center',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 16,
                            ),
                          ),
                          Text('Kadak Store aur apps ke updates dekho'),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              KadakSectionHeader(title: 'Downloads', tokens: tokens),
              const SizedBox(height: 12),
              if (manager.tasks.isEmpty)
                GlassCard(
                  tokens: tokens,
                  child: Text(
                    'Abhi koi download nahi hai. Kisi app par download '
                    'dabao, asal progress yahan dikhega.',
                    style: TextStyle(color: tokens.textSecondary),
                  ),
                )
              else
                for (final task in manager.tasks) ...[
                  _DownloadTile(task: task, tokens: tokens),
                  const SizedBox(height: 10),
                ],
              const SizedBox(height: 18),
              KadakSectionHeader(title: 'Saved Apps', tokens: tokens),
              const SizedBox(height: 12),
              catalogAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (_, _) => Text(
                  'Catalog nahi aaya.',
                  style: TextStyle(color: tokens.textSecondary),
                ),
                data: (catalog) {
                  final saved = catalog.apps
                      .where((a) => bookmarks.contains(a.slug))
                      .toList();
                  if (saved.isEmpty) {
                    return Text(
                      'Abhi koi app save nahi hai. App kholkar bookmark dabao.',
                      style: TextStyle(color: tokens.textSecondary),
                    );
                  }
                  return Column(
                    children: [
                      for (final app in saved) ...[
                        CompactAppCard(
                          app: app,
                          tokens: tokens,
                          onTap: () => context.push('/app/${app.slug}'),
                        ),
                        const SizedBox(height: 10),
                      ],
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// My Apps download tile — App Details wala hi animated panel, wahi
/// shared task, isliye progress dono jagah hamesha sync.
class _DownloadTile extends ConsumerWidget {
  const _DownloadTile({required this.task, required this.tokens});
  final DownloadTask task;
  final KadakTokens tokens;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final manager = ref.read(downloadManagerProvider);
    final reduceMotion = ref.watch(settingsProvider).reduceMotion;
    final catalog = ref.watch(catalogProvider).valueOrNull;
    final matches = catalog?.apps.where((a) => a.slug == task.slug);
    final app = (matches == null || matches.isEmpty) ? null : matches.first;
    final installed = ref.watch(installedAppsProvider)[task.slug];
    if (app != null && installed == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ref.read(installedAppsProvider.notifier).check(app);
      });
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DownloadExperiencePanel(
          task: task,
          tokens: tokens,
          reduceMotion: reduceMotion,
          onInstall: () => installWithPermission(
            context,
            ref,
            tokens: tokens,
            filePath: task.filePath,
            onRedownload: () => manager.retry(task),
          ),
          onRedownload: () => manager.retry(task),
        ),
        if (app != null && installed?.installed == true) ...[
          const SizedBox(height: 10),
          InstalledActions(app: app),
        ],
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: () => manager.remove(task),
            icon: const Icon(Icons.delete_outline, size: 18),
            label: const Text('Remove'),
          ),
        ),
      ],
    );
  }
}

/// Update Center — Kadak Store self-update + catalog ke latest apps.
class UpdateCenterScreen extends ConsumerWidget {
  const UpdateCenterScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = ref.watch(themeProvider);
    final selfUpdate = ref.watch(selfUpdateProvider);
    final catalogAsync = ref.watch(catalogProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Update Center'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Dobara check karo',
            onPressed: () {
              ref.invalidate(selfUpdateProvider);
              ref.invalidate(catalogProvider);
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 28),
        children: [
          KadakSectionHeader(title: 'Kadak Store', tokens: tokens),
          const SizedBox(height: 12),
          selfUpdate.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, _) => GlassCard(
              tokens: tokens,
              child: const Text('Update check nahi ho paya.'),
            ),
            data: (info) {
              if (info == null) {
                return GlassCard(
                  tokens: tokens,
                  child: Row(
                    children: [
                      Icon(Icons.check_circle, color: tokens.success),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Kadak Store ${KadakVersion.current} — '
                          'sabse naya version hai ya naya release abhi '
                          'GitHub par nahi aaya.',
                        ),
                      ),
                    ],
                  ),
                );
              }
              return GlassCard(
                tokens: tokens,
                selected: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'NEW UPDATE AVAILABLE',
                      style: TextStyle(
                        color: tokens.accent,
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Kadak Store ${KadakVersion.current} → ${info.version}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 18,
                      ),
                    ),
                    if (info.apkSizeBytes != null)
                      Text('Size: ${formatBytes(info.apkSizeBytes)}'),
                    if (info.changelog.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Text(info.changelog),
                    ],
                    const SizedBox(height: 16),
                    PrimaryButton(
                      label: 'DOWNLOAD UPDATE',
                      tokens: tokens,
                      icon: Icons.download,
                      onPressed: () async {
                        final installed = await ref.read(
                          installedVersionProvider.future,
                        );
                        if (!context.mounted) return;
                        await showKadakUpdatePopup(
                          context,
                          tokens: tokens,
                          info: info,
                          installedVersion: installed,
                          reduceMotion:
                              ref.read(settingsProvider).reduceMotion ||
                              MediaQuery.disableAnimationsOf(context),
                        );
                      },
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 24),
          KadakSectionHeader(
            title: 'Recently Updated Apps',
            subtitle: 'Catalog ki sabse nayi date wale apps',
            tokens: tokens,
          ),
          const SizedBox(height: 12),
          catalogAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, _) => EmptyState(
              tokens: tokens,
              title: 'Catalog nahi aaya',
              message: 'Internet check karke dobara try karo.',
              actionLabel: 'Dobara try karo',
              onAction: () => ref.invalidate(catalogProvider),
            ),
            data: (catalog) => Column(
              children: [
                for (final app in catalog.dailyUpdates.take(10)) ...[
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
            ),
          ),
        ],
      ),
    );
  }
}
