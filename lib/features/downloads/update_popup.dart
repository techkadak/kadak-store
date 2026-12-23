import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/configuration/app_config.dart';
import '../../core/utilities/format.dart';
import '../../design_system/tokens/kadak_tokens.dart';
import '../../shared/providers/app_providers.dart';
import '../../shared/widgets/buttons/kadak_buttons.dart';
import '../../shared/widgets/progress/download_progress.dart';
import 'download_manager.dart';
import 'install_flow.dart';
import 'update_service.dart';

const selfUpdateSlug = 'kadak-store-self';

/// App khulte hi premium update popup — poori detail, download aur
/// install sab popup ke andar hi. Download section jaana nahi padta.
Future<void> showKadakUpdatePopup(
  BuildContext context, {
  required KadakTokens tokens,
  required SelfUpdateInfo info,
  required String installedVersion,
  required bool reduceMotion,
  VoidCallback? onLater,
}) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (context) => _UpdatePopup(
      tokens: tokens,
      info: info,
      installedVersion: installedVersion,
      reduceMotion: reduceMotion,
      onLater: onLater,
    ),
  );
}

class _UpdatePopup extends ConsumerStatefulWidget {
  const _UpdatePopup({
    required this.tokens,
    required this.info,
    required this.installedVersion,
    required this.reduceMotion,
    this.onLater,
  });

  final KadakTokens tokens;
  final SelfUpdateInfo info;
  final String installedVersion;
  final bool reduceMotion;
  final VoidCallback? onLater;

  @override
  ConsumerState<_UpdatePopup> createState() => _UpdatePopupState();
}

class _UpdatePopupState extends ConsumerState<_UpdatePopup> {
  bool _started = false;
  bool _installerOpened = false;

  KadakTokens get tokens => widget.tokens;
  SelfUpdateInfo get info => widget.info;

  void _start() {
    if (info.apkUrl == null) return;
    setState(() => _started = true);
    ref
        .read(downloadManagerProvider)
        .startTask(
          slug: selfUpdateSlug,
          name: 'Kadak Store',
          url: info.apkUrl!,
          version: info.version,
          totalBytes: info.apkSizeBytes,
          expectedSha256: info.apkSha256,
        );
  }

  String get _cleanChangelog => info.changelog
      .split('\n')
      .map(
        (line) => line
            .replaceAll(RegExp(r'^#{1,6}\s*'), '')
            .replaceAll('**', '')
            .replaceAll('`', '')
            .trimRight(),
      )
      .join('\n')
      .trim();

  @override
  Widget build(BuildContext context) {
    final manager = ref.watch(downloadManagerProvider);
    final task = manager.taskFor(selfUpdateSlug, version: info.version);
    final active =
        task != null &&
        (task.status == DownloadStatus.downloading ||
            task.status == DownloadStatus.preparing ||
            task.status == DownloadStatus.queued);
    final showProgress = _started || task != null;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: widget.reduceMotion ? 1 : 0, end: 1),
        duration: Duration(milliseconds: widget.reduceMotion ? 0 : 420),
        curve: Curves.easeOutBack,
        builder: (context, t, child) => Opacity(
          opacity: t.clamp(0.0, 1.0),
          child: Transform.scale(scale: 0.88 + 0.12 * t, child: child),
        ),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 460),
          decoration: BoxDecoration(
            color: tokens.surface,
            borderRadius: tokens.cardBorderRadius,
            border: Border.all(
              color: tokens.accent.withValues(alpha: 0.65),
              width: tokens.borderWidth + 0.6,
            ),
            boxShadow: [
              BoxShadow(
                color: tokens.accent.withValues(alpha: 0.35),
                blurRadius: 34,
                spreadRadius: 2,
              ),
              ...tokens.shadow(),
            ],
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _header(context),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _chip(
                            Icons.phone_android,
                            'Abhi: v${widget.installedVersion}',
                          ),
                          _chip(Icons.rocket_launch, 'Naya: v${info.version}'),
                          if (info.apkSizeBytes != null)
                            _chip(
                              Icons.sd_storage,
                              formatBytes(info.apkSizeBytes),
                            ),
                        ],
                      ),
                      if (_cleanChangelog.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        const Text(
                          "What's New ✨",
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 6),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxHeight: 150),
                          child: SingleChildScrollView(
                            child: Text(
                              _cleanChangelog,
                              style: TextStyle(
                                color: tokens.textSecondary,
                                height: 1.45,
                              ),
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 18),
                      if (showProgress && task != null)
                        _progressSection(task, active)
                      else
                        _idleSection(context),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _header(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 18, 12, 18),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: tokens.accentGradient),
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(tokens.cardRadius),
        ),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.asset(
              KadakAssets.updateRobot,
              width: 64,
              height: 64,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) =>
                  Icon(Icons.system_update, size: 52, color: tokens.onAccent),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'NEW UPDATE AVAILABLE 🚀',
                  style: TextStyle(
                    color: tokens.onAccent.withValues(alpha: 0.85),
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.1,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Kadak Store v${info.version}',
                  style: TextStyle(
                    color: tokens.onAccent,
                    fontSize: 21,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(
                  'Download aur install yahin se ho jayega',
                  style: TextStyle(
                    color: tokens.onAccent.withValues(alpha: 0.9),
                    fontSize: 12.5,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Band karo',
            onPressed: () => Navigator.of(context).pop(),
            icon: Icon(Icons.close, color: tokens.onAccent),
          ),
        ],
      ),
    );
  }

  Widget _chip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: tokens.surfaceRaised,
        borderRadius: tokens.buttonBorderRadius,
        border: Border.all(color: tokens.border, width: tokens.borderWidth),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: tokens.accent),
          const SizedBox(width: 6),
          Text(label, style: const TextStyle(fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }

  Widget _idleSection(BuildContext context) {
    if (info.apkUrl == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Is update ka APK yahan nahi mila. Official release page se '
            'download kar sakte ho.',
            style: TextStyle(color: tokens.textSecondary),
          ),
          const SizedBox(height: 14),
          PrimaryButton(
            label: 'Release Page Kholo',
            tokens: tokens,
            icon: Icons.open_in_new,
            onPressed: () => launchUrl(
              Uri.parse(info.releaseUrl),
              mode: LaunchMode.externalApplication,
            ),
          ),
          const SizedBox(height: 10),
          SecondaryButton(
            label: 'Later',
            tokens: tokens,
            onPressed: () {
              widget.onLater?.call();
              Navigator.of(context).pop();
            },
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PrimaryButton(
          label: 'Update Now — Yahi Download Karo',
          tokens: tokens,
          icon: Icons.download_rounded,
          onPressed: _start,
        ),
        const SizedBox(height: 10),
        SecondaryButton(
          label: 'Later',
          tokens: tokens,
          onPressed: () {
            widget.onLater?.call();
            Navigator.of(context).pop();
          },
        ),
      ],
    );
  }

  Widget _progressSection(DownloadTask task, bool active) {
    final manager = ref.read(downloadManagerProvider);
    final paused = task.status == DownloadStatus.paused;
    final completed = task.status == DownloadStatus.completed;
    final failed =
        task.status == DownloadStatus.failed ||
        task.status == DownloadStatus.cancelled;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(switch (task.status) {
          DownloadStatus.preparing ||
          DownloadStatus.queued => 'Download taiyaar ho raha hai…',
          DownloadStatus.downloading => 'Update download ho raha hai ⬇️',
          DownloadStatus.paused => 'Download ruka hua hai',
          DownloadStatus.completed => 'Download Complete ✅ Ab install karo',
          DownloadStatus.failed => 'Download fail ho gaya',
          DownloadStatus.cancelled => 'Download cancel ho gaya',
        }, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
        const SizedBox(height: 12),
        DownloadProgressBar(
          tokens: tokens,
          downloadedBytes: task.downloadedBytes,
          totalBytes: task.totalBytes,
          speedBytesPerSecond: task.speedBytesPerSecond,
        ),
        if (task.eta != null && active && !paused)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              'Lagbhag ${task.eta!.inMinutes > 0 ? '${task.eta!.inMinutes} min ' : ''}${task.eta!.inSeconds % 60} sec bacha',
              style: TextStyle(color: tokens.textSecondary, fontSize: 12),
            ),
          ),
        if (failed && task.error != null) ...[
          const SizedBox(height: 8),
          Text(task.error!, style: TextStyle(color: tokens.error)),
        ],
        const SizedBox(height: 16),
        if (completed) ...[
          PrimaryButton(
            label: _installerOpened ? 'Installer Phir Kholo' : 'Install Karo',
            tokens: tokens,
            icon: Icons.install_mobile,
            onPressed: () async {
              final opened = await installWithPermission(
                context,
                ref,
                tokens: tokens,
                filePath: task.filePath,
                onRedownload: _start,
              );
              if (opened && mounted) {
                setState(() => _installerOpened = true);
              }
            },
          ),
          const SizedBox(height: 10),
          SecondaryButton(
            label: 'Band Karo',
            tokens: tokens,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ] else if (failed) ...[
          PrimaryButton(
            label: 'Retry — Phir Download Karo',
            tokens: tokens,
            icon: Icons.refresh,
            onPressed: _start,
          ),
          const SizedBox(height: 10),
          SecondaryButton(
            label: 'Later',
            tokens: tokens,
            onPressed: () {
              widget.onLater?.call();
              Navigator.of(context).pop();
            },
          ),
        ] else ...[
          Row(
            children: [
              Expanded(
                child: PrimaryButton(
                  label: paused ? 'Resume' : 'Pause',
                  tokens: tokens,
                  icon: paused ? Icons.play_arrow : Icons.pause,
                  onPressed: () =>
                      paused ? manager.resume(task) : manager.pause(task),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: SecondaryButton(
                  label: 'Cancel',
                  tokens: tokens,
                  icon: Icons.close,
                  onPressed: () => manager.cancel(task),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SecondaryButton(
            label: 'Background Mein Chalao',
            tokens: tokens,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ],
    );
  }
}
