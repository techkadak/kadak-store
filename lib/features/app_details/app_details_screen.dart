import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/utilities/format.dart';
import '../../design_system/components/state_views.dart';
import '../../design_system/tokens/kadak_tokens.dart';
import '../../shared/models/catalog_app.dart';
import '../../shared/providers/app_providers.dart';
import '../../shared/widgets/progress/download_progress.dart';
import '../downloads/download_manager.dart';
import '../downloads/install_flow.dart';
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
                        Text(
                          '${app.category} • ${app.platformLabel}',
                          style: text.bodyMedium,
                        ),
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
              _InlineDownload(app: app, tokens: tokens),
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

/// Inline download — isi screen par asal progress, My Apps same task.
class _InlineDownload extends ConsumerWidget {
  const _InlineDownload({required this.app, required this.tokens});
  final CatalogApp app;
  final KadakTokens tokens;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // PC-only app par APK button kabhi nahi — official page hi rasta hai.
    if (app.pcOnly || !app.hasDirectApk) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (app.pcOnly) ...[
            Text(
              'Available on PC',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: tokens.accent,
                fontWeight: FontWeight.w900,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 10),
          ],
          FilledButton.icon(
            onPressed: () => launchUrl(
              Uri.parse(app.link.isNotEmpty ? app.link : app.downloadUrl),
              mode: LaunchMode.externalApplication,
            ),
            icon: const Icon(Icons.open_in_new),
            label: const Text('Official Page Kholo'),
          ),
        ],
      );
    }
    final manager = ref.watch(downloadManagerProvider);
    final task = manager.taskFor(app.slug);
    final reduceMotion = ref.watch(settingsProvider).reduceMotion;
    Widget child;
    if (task == null || task.status == DownloadStatus.cancelled) {
      child = FilledButton.icon(
        key: const ValueKey('idle'),
        onPressed: () => manager.startApp(app),
        icon: const Icon(Icons.download),
        label: Text('Download APK • ${formatBytes(app.apkSizeBytes)}'),
      );
    } else if (task.status == DownloadStatus.preparing ||
        task.status == DownloadStatus.queued) {
      child = FilledButton.icon(
        key: ValueKey('preparing'),
        onPressed: null,
        icon: SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
        label: Text('Preparing download...'),
      );
    } else if (task.status == DownloadStatus.completed) {
      child = Column(
        key: const ValueKey('completed'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Download Complete',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          FilledButton.icon(
            onPressed: task.filePath == null
                ? null
                : () => installWithPermission(
                    context,
                    ref,
                    tokens: tokens,
                    filePath: task.filePath!,
                  ),
            icon: const Icon(Icons.install_mobile),
            label: const Text('Install'),
          ),
        ],
      );
    } else if (task.status == DownloadStatus.failed) {
      child = Column(
        key: const ValueKey('failed'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            task.error ?? 'Download fail hua.',
            style: TextStyle(color: tokens.error),
          ),
          const SizedBox(height: 10),
          FilledButton.icon(
            onPressed: () => manager.retry(task),
            icon: const Icon(Icons.refresh),
            label: const Text('Retry'),
          ),
        ],
      );
    } else {
      final paused = task.status == DownloadStatus.paused;
      child = Column(
        key: const ValueKey('downloading'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DownloadProgressBar(
            tokens: tokens,
            downloadedBytes: task.downloadedBytes,
            totalBytes: task.totalBytes,
            speedBytesPerSecond: task.speedBytesPerSecond,
          ),
          if (task.eta != null && !paused)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                'Lagbhag ${task.eta!.inMinutes > 0 ? '${task.eta!.inMinutes} min ' : ''}${task.eta!.inSeconds % 60} sec bacha',
                style: TextStyle(color: tokens.textSecondary, fontSize: 12),
              ),
            ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: () =>
                      paused ? manager.resume(task) : manager.pause(task),
                  icon: Icon(paused ? Icons.play_arrow : Icons.pause),
                  label: Text(paused ? 'Resume' : 'Pause'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => manager.cancel(task),
                  icon: const Icon(Icons.close),
                  label: const Text('Cancel'),
                ),
              ),
            ],
          ),
        ],
      );
    }
    return AnimatedSwitcher(
      duration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 300),
      child: child,
    );
  }
}
