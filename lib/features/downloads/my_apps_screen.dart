import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/utilities/format.dart';
import '../../design_system/components/state_views.dart';
import '../../design_system/tokens/kadak_tokens.dart';
import '../../shared/models/catalog_app.dart';
import '../../shared/providers/app_providers.dart';
import '../../shared/widgets/buttons/kadak_buttons.dart';
import '../../shared/widgets/cards/kadak_cards.dart';
import '../../shared/widgets/dialogs/kadak_dialogs.dart';
import '../../shared/widgets/progress/download_progress.dart';
import 'download_manager.dart';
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
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 28),
          children: [
            Text(
              'My Apps',
              style: Theme.of(
                context,
              ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900),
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
    );
  }
}

class _DownloadTile extends ConsumerWidget {
  const _DownloadTile({required this.task, required this.tokens});
  final DownloadTask task;
  final KadakTokens tokens;

  String get _statusLabel => switch (task.status) {
    DownloadStatus.queued => 'Queue mein hai',
    DownloadStatus.downloading => 'Download ho raha hai',
    DownloadStatus.paused => 'Ruka hua hai',
    DownloadStatus.completed => 'Download ho gaya',
    DownloadStatus.failed => 'Fail ho gaya',
    DownloadStatus.cancelled => 'Cancel ho gaya',
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final manager = ref.read(downloadManagerProvider);
    return GlassCard(
      tokens: tokens,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  task.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
              ),
              Text(
                _statusLabel,
                style: TextStyle(color: tokens.accent, fontSize: 12),
              ),
            ],
          ),
          if (task.version != null)
            Text(
              'Version ${task.version}',
              style: TextStyle(color: tokens.textSecondary, fontSize: 12),
            ),
          const SizedBox(height: 12),
          DownloadProgressBar(
            tokens: tokens,
            downloadedBytes: task.downloadedBytes,
            totalBytes: task.totalBytes,
            speedBytesPerSecond: task.speedBytesPerSecond,
          ),
          if (task.error != null) ...[
            const SizedBox(height: 8),
            Text(task.error!, style: TextStyle(color: tokens.error)),
          ],
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              if (task.status == DownloadStatus.downloading)
                SecondaryButton(
                  label: 'Pause',
                  tokens: tokens,
                  icon: Icons.pause,
                  onPressed: () => manager.pause(task),
                ),
              if (task.status == DownloadStatus.paused ||
                  task.status == DownloadStatus.cancelled)
                PrimaryButton(
                  label: 'Resume',
                  tokens: tokens,
                  icon: Icons.play_arrow,
                  onPressed: () => manager.resume(task),
                ),
              if (task.status == DownloadStatus.failed)
                PrimaryButton(
                  label: 'Retry',
                  tokens: tokens,
                  icon: Icons.refresh,
                  onPressed: () => manager.retry(task),
                ),
              if (task.status == DownloadStatus.completed &&
                  task.filePath != null)
                PrimaryButton(
                  label: 'Install',
                  tokens: tokens,
                  icon: Icons.install_mobile,
                  onPressed: () async {
                    final ok = await InstallerChannel.installApk(
                      task.filePath!,
                    );
                    if (!ok && context.mounted) {
                      await showInfoDialog(
                        context,
                        tokens: tokens,
                        title: 'Install permission chahiye',
                        message:
                            'Android settings mein Kadak Store ko '
                            '"Install unknown apps" permission do, phir '
                            'Install dabao. Install hamesha Android ke '
                            'official dialog se hoga.',
                      );
                    }
                  },
                ),
              if (task.status != DownloadStatus.completed)
                SecondaryButton(
                  label: 'Cancel',
                  tokens: tokens,
                  icon: Icons.close,
                  onPressed: () => manager.cancel(task),
                ),
              SecondaryButton(
                label: 'Remove',
                tokens: tokens,
                icon: Icons.delete_outline,
                onPressed: () => manager.remove(task),
              ),
            ],
          ),
        ],
      ),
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
                        if (info.apkUrl != null) {
                          final manager = ref.read(downloadManagerProvider);
                          final task = DownloadTask(
                            slug: 'kadak-store-self',
                            name: 'Kadak Store',
                            url: info.apkUrl!,
                            version: info.version,
                            totalBytes: info.apkSizeBytes,
                          );
                          manager.tasks.insert(0, task);
                          await manager.resume(task);
                          if (context.mounted) context.go('/my-apps');
                        } else {
                          await launchUrl(
                            Uri.parse(info.releaseUrl),
                            mode: LaunchMode.externalApplication,
                          );
                        }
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
                      await ref.read(downloadManagerProvider).startApp(app);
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
