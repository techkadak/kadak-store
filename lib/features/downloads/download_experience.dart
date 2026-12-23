import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utilities/format.dart';
import '../../design_system/tokens/kadak_tokens.dart';
import '../../shared/providers/app_providers.dart';
import 'download_manager.dart';
import 'install_flow.dart';

/// Reference (Rohit ki photo) jaisa download experience — animated glass
/// panel, asal progress/speed/ETA, Pause/Resume/Cancel, complete popup
/// Install Now/Open File/Share. Fake progress kabhi nahi; rang saare
/// theme tokens se, isliye har theme mein panel usi theme ka lagta hai.
String formatSpeed(double bytesPerSecond) =>
    bytesPerSecond <= 0 ? '—' : '${formatBytes(bytesPerSecond.round())}/s';

String formatEta(Duration? eta) {
  if (eta == null) return '—';
  if (eta.inSeconds < 60) return '~ ${eta.inSeconds} sec left';
  if (eta.inMinutes < 60) {
    return '~ ${eta.inMinutes} min ${eta.inSeconds % 60} sec left';
  }
  return '~ ${eta.inHours} ghante ${eta.inMinutes % 60} min left';
}

String apkFileName(DownloadTask task) {
  final path = task.filePath;
  if (path != null && path.isNotEmpty) {
    final name = path.split('/').last;
    if (name.isNotEmpty) return name;
  }
  return '${task.slug}.apk';
}

/// Saved location — asal folder, jhootha "Downloads/" path kabhi nahi.
String apkSavedLocation(DownloadTask task) {
  final path = task.filePath;
  if (path == null || path.isEmpty) return 'Kadak Store downloads folder';
  final parts = path.split('/');
  if (parts.length >= 2) return 'Saved in: …/${parts[parts.length - 2]}';
  return 'Saved in: Kadak Store downloads folder';
}

class _TaskIcon extends StatelessWidget {
  const _TaskIcon({required this.task, required this.tokens});
  final DownloadTask task;
  final KadakTokens tokens;
  final double size = 58;

  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: tokens.surfaceRaised,
        borderRadius: BorderRadius.circular(size * 0.28),
        border: Border.all(color: tokens.border, width: tokens.borderWidth),
      ),
      child: Icon(Icons.android, color: tokens.accent, size: size * 0.5),
    );
    final url = task.iconUrl;
    if (url == null || url.isEmpty || url.toLowerCase().endsWith('.svg')) {
      return fallback;
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.28),
      child: CachedNetworkImage(
        imageUrl: url,
        width: size,
        height: size,
        fit: BoxFit.cover,
        placeholder: (_, _) => fallback,
        errorWidget: (_, _, _) => fallback,
      ),
    );
  }
}

/// Animated download panel — App Details aur My Apps dono yahi use karte
/// hain, task shared hai isliye dono jagah hamesha sync rehta hai.
class DownloadExperiencePanel extends ConsumerWidget {
  const DownloadExperiencePanel({
    super.key,
    required this.task,
    required this.tokens,
    this.icon,
    this.onInstall,
    this.onRedownload,
    this.reduceMotion = false,
  });

  final DownloadTask task;
  final KadakTokens tokens;
  final Widget? icon;
  final VoidCallback? onInstall;
  final VoidCallback? onRedownload;
  final bool reduceMotion;

  String get _title => switch (task.status) {
    DownloadStatus.preparing || DownloadStatus.queued => 'Preparing Download…',
    DownloadStatus.downloading => 'Downloading',
    DownloadStatus.paused => 'Download Paused',
    DownloadStatus.completed => 'Download Complete!',
    DownloadStatus.failed => 'Download Failed',
    DownloadStatus.cancelled => 'Download Cancelled',
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final manager = ref.read(downloadManagerProvider);
    final fraction = task.fraction;
    final active =
        task.status == DownloadStatus.downloading ||
        task.status == DownloadStatus.preparing ||
        task.status == DownloadStatus.queued ||
        task.status == DownloadStatus.paused;
    final panel = Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [tokens.surfaceRaised, tokens.surface],
        ),
        borderRadius: tokens.cardBorderRadius,
        border: Border.all(
          color: tokens.accent.withValues(alpha: 0.55),
          width: tokens.borderWidth,
        ),
        boxShadow: tokens.shadow(strong: true),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  _title,
                  style: TextStyle(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w900,
                    fontSize: 19,
                  ),
                ),
              ),
              if (task.status == DownloadStatus.completed)
                Icon(Icons.verified, color: tokens.success, size: 22),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              icon ?? _TaskIcon(task: task, tokens: tokens),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      task.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: tokens.textPrimary,
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      [
                        if (task.version != null) 'v${task.version}',
                        formatBytes(task.totalBytes),
                      ].join('  •  '),
                      style: TextStyle(
                        color: tokens.textSecondary,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
              if (fraction != null && active)
                Text(
                  '${(fraction * 100).toStringAsFixed(0)}%',
                  style: TextStyle(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w900,
                    fontSize: 20,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          // Progress asal fraction tak hi animate hota hai — aage nahi.
          TweenAnimationBuilder<double>(
            tween: Tween(end: fraction ?? 0),
            duration: reduceMotion
                ? Duration.zero
                : const Duration(milliseconds: 450),
            curve: Curves.easeOutCubic,
            builder: (context, value, _) => ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: task.status == DownloadStatus.completed
                    ? 1
                    : (fraction == null ? null : value),
                minHeight: 9,
                backgroundColor: tokens.backgroundElevated,
                color: tokens.accent,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(Icons.download, size: 16, color: tokens.textSecondary),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  '${formatBytes(task.downloadedBytes)} / '
                  '${formatBytes(task.totalBytes)}',
                  style: TextStyle(color: tokens.textSecondary, fontSize: 13),
                ),
              ),
              if (task.status == DownloadStatus.downloading) ...[
                Icon(Icons.speed, size: 16, color: tokens.textSecondary),
                const SizedBox(width: 5),
                Text(
                  formatSpeed(task.speedBytesPerSecond),
                  style: TextStyle(color: tokens.textSecondary, fontSize: 13),
                ),
              ],
            ],
          ),
          if (task.error != null && task.status == DownloadStatus.failed) ...[
            const SizedBox(height: 10),
            Text(task.error!, style: TextStyle(color: tokens.error)),
          ],
          const SizedBox(height: 16),
          if (task.status == DownloadStatus.downloading ||
              task.status == DownloadStatus.preparing ||
              task.status == DownloadStatus.queued)
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: task.status == DownloadStatus.downloading
                        ? () => manager.pause(task)
                        : null,
                    icon: const Icon(Icons.pause),
                    label: const Text('Pause'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => manager.cancel(task),
                    icon: const Icon(Icons.close),
                    label: const Text('Cancel'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: tokens.error,
                      side: BorderSide(color: tokens.error),
                    ),
                  ),
                ),
              ],
            )
          else if (task.status == DownloadStatus.paused ||
              task.status == DownloadStatus.cancelled)
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => manager.resume(task),
                    icon: const Icon(Icons.play_arrow),
                    label: const Text('Resume'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => manager.cancel(task),
                    icon: const Icon(Icons.close),
                    label: const Text('Cancel'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: tokens.error,
                      side: BorderSide(color: tokens.error),
                    ),
                  ),
                ),
              ],
            )
          else if (task.status == DownloadStatus.failed)
            FilledButton.icon(
              onPressed: () => manager.retry(task),
              icon: const Icon(Icons.refresh),
              label: const Text('Retry Download'),
            )
          else if (task.status == DownloadStatus.completed)
            FilledButton.icon(
              onPressed: onInstall,
              icon: const Icon(Icons.install_mobile),
              label: const Text('Install Now'),
            ),
          if (active) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: tokens.backgroundElevated.withValues(alpha: 0.55),
                borderRadius: BorderRadius.circular(tokens.cardRadius * 0.7),
                border: Border.all(color: tokens.border),
              ),
              child: Row(
                children: [
                  _Stat(
                    tokens: tokens,
                    icon: Icons.schedule,
                    value: task.status == DownloadStatus.paused
                        ? 'Paused'
                        : formatEta(task.eta),
                    label: 'Estimated time',
                  ),
                  _Stat(
                    tokens: tokens,
                    icon: Icons.wifi,
                    value: formatSpeed(task.speedBytesPerSecond),
                    label: 'Download speed',
                  ),
                  _Stat(
                    tokens: tokens,
                    icon: Icons.description_outlined,
                    value: 'APK',
                    label: 'File type',
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
    if (reduceMotion) return panel;
    // Status badalne par halka slide+scale entrance — button se panel
    // banne ka feel, bina fake progress ke.
    return TweenAnimationBuilder<double>(
      key: ValueKey('panel-${task.slug}-${task.status.name}'),
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, 14 * (1 - t)),
          child: Transform.scale(scale: 0.97 + 0.03 * t, child: child),
        ),
      ),
      child: panel,
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({
    required this.tokens,
    required this.icon,
    required this.value,
    required this.label,
  });
  final KadakTokens tokens;
  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, color: tokens.textSecondary, size: 19),
          const SizedBox(height: 5),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: tokens.textPrimary,
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
          ),
          Text(label, style: TextStyle(color: tokens.textMuted, fontSize: 11)),
        ],
      ),
    );
  }
}

/// Download Complete popup — animated neon check, asal filename/size/
/// location, Install Now / Open File / Share teeno asal kaam karte hain.
Future<void> showDownloadCompletePopup(
  BuildContext context, {
  required DownloadTask task,
  required KadakTokens tokens,
  required VoidCallback onInstall,
  bool reduceMotion = false,
}) {
  return showDialog<void>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.62),
    builder: (dialogContext) {
      final card = Container(
        padding: const EdgeInsets.fromLTRB(22, 26, 22, 20),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [tokens.surfaceRaised, tokens.surface],
          ),
          borderRadius: tokens.cardBorderRadius,
          border: Border.all(
            color: tokens.accent.withValues(alpha: 0.6),
            width: tokens.borderWidth,
          ),
          boxShadow: tokens.shadow(strong: true),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Align(
              alignment: Alignment.topRight,
              child: IconButton(
                tooltip: 'Band karo',
                icon: Icon(Icons.close, color: tokens.textSecondary),
                onPressed: () => Navigator.of(dialogContext).pop(),
              ),
            ),
            Center(
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: reduceMotion
                    ? Duration.zero
                    : const Duration(milliseconds: 650),
                curve: Curves.elasticOut,
                builder: (context, t, child) =>
                    Transform.scale(scale: t, child: child),
                child: Container(
                  width: 92,
                  height: 92,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: tokens.accent, width: 4),
                    boxShadow: [
                      BoxShadow(
                        color: tokens.accent.withValues(alpha: 0.45),
                        blurRadius: 28,
                      ),
                    ],
                  ),
                  child: Icon(Icons.check, color: tokens.accent, size: 52),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'Download Complete!',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: tokens.textPrimary,
                fontWeight: FontWeight.w900,
                fontSize: 23,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              apkFileName(task),
              textAlign: TextAlign.center,
              style: TextStyle(
                color: tokens.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${formatBytes(task.totalBytes ?? task.downloadedBytes)}'
              '  •  ${apkSavedLocation(task)}',
              textAlign: TextAlign.center,
              style: TextStyle(color: tokens.textSecondary, fontSize: 12.5),
            ),
            const SizedBox(height: 22),
            FilledButton.icon(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                onInstall();
              },
              icon: const Icon(Icons.install_mobile),
              label: const Text('Install Now'),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final path = task.filePath;
                      final ok =
                          path != null &&
                          await InstallerChannel.openApkFile(path);
                      if (!ok && dialogContext.mounted) {
                        ScaffoldMessenger.of(dialogContext).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'File nahi khuli. Install Now dabao.',
                            ),
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.folder_open_outlined),
                    label: const Text('Open File'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final path = task.filePath;
                      final ok =
                          path != null &&
                          await InstallerChannel.shareApk(path, task.name);
                      if (!ok && dialogContext.mounted) {
                        ScaffoldMessenger.of(dialogContext).showSnackBar(
                          const SnackBar(
                            content: Text('Share nahi khula. Dobara try karo.'),
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.share_outlined),
                    label: const Text('Share'),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
      return Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 22),
        child: reduceMotion
            ? card
            : TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: const Duration(milliseconds: 480),
                curve: Curves.easeOutCubic,
                builder: (context, t, child) => Opacity(
                  opacity: t,
                  child: Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()
                      ..setEntry(3, 2, 0.0012)
                      ..rotateY((1 - t) * math.pi / 2.6)
                      ..scaleByDouble(0.9 + 0.1 * t, 0.9 + 0.1 * t, 1, 1),
                    child: child,
                  ),
                ),
                child: card,
              ),
      );
    },
  );
}

/// Install helper jo complete popup ke Install Now se bhi chalta hai.
Future<void> installTaskWithPermission(
  BuildContext context,
  WidgetRef ref, {
  required DownloadTask task,
  required KadakTokens tokens,
  VoidCallback? onRedownload,
}) => installWithPermission(
  context,
  ref,
  tokens: tokens,
  filePath: task.filePath,
  onRedownload: onRedownload,
);
