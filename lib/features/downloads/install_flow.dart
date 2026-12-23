import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../design_system/tokens/kadak_tokens.dart';
import '../../shared/providers/app_providers.dart';
import 'download_manager.dart';

void _snack(BuildContext context, String message) {
  if (!context.mounted) return;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// Installer status states — ready / waiting / failed / cancelled-note.
/// Installation successful kabhi fake nahi bolte; Android confirm kare
/// tabhi asal hai, isliye waiting dialog sach batata hai.
Future<void> showInstallerStatusDialog(
  BuildContext context, {
  required KadakTokens tokens,
  required String title,
  required String message,
  required IconData icon,
  String buttonLabel = 'Theek Hai',
  VoidCallback? onButton,
  String? secondLabel,
  VoidCallback? onSecond,
}) async {
  if (!context.mounted) return;
  await showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: tokens.surface,
      shape: RoundedRectangleBorder(
        borderRadius: tokens.cardBorderRadius,
        side: BorderSide(
          color: tokens.accent.withValues(alpha: 0.55),
          width: tokens.borderWidth,
        ),
      ),
      title: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: tokens.accent.withValues(alpha: 0.16),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: tokens.accent),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.w900),
            ),
          ),
        ],
      ),
      content: Text(message),
      actions: [
        if (secondLabel != null)
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              onSecond?.call();
            },
            child: Text(secondLabel),
          ),
        FilledButton(
          onPressed: () {
            Navigator.of(context).pop();
            onButton?.call();
          },
          child: Text(buttonLabel),
        ),
      ],
    ),
  );
}

/// Install flow — har haal mein feedback, dead button kabhi nahi.
/// File gayab ho, permission na ho, ya installer na khule — user ko
/// wajah aur agla step hamesha dikhta hai. Settings se wapas aane par
/// granted ho toh pending install khud continue hota hai.
Future<bool> installWithPermission(
  BuildContext context,
  WidgetRef ref, {
  required KadakTokens tokens,
  required String? filePath,
  VoidCallback? onRedownload,
}) async {
  final manager = ref.read(downloadManagerProvider);
  if (manager.installInProgress) {
    _snack(context, 'Install shuru ho raha hai, ek second ruko…');
    return false;
  }
  if (!DownloadManager.apkFileReady(filePath)) {
    if (!context.mounted) return false;
    final redownload = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: tokens.surface,
        shape: RoundedRectangleBorder(
          borderRadius: tokens.cardBorderRadius,
          side: BorderSide(color: tokens.border, width: tokens.borderWidth),
        ),
        title: const Text(
          'APK file nahi mili',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        content: const Text(
          'Download ki hui file phone mein nahi mil rahi, isliye install '
          'nahi ho sakta. Dobara download karke phir Install dabao.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Baad Mein'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Dobara Download Karo'),
          ),
        ],
      ),
    );
    if (redownload == true) onRedownload?.call();
    return false;
  }

  manager.setInstallInProgress(true);
  try {
    if (await InstallerChannel.canInstall()) {
      var result = await InstallerChannel.installApk(filePath!);
      if (!result.ok && result.reason != 'invalid_apk') {
        // Ek automatic retry — user ko 2-3 baar click na karna pade.
        await Future<void>.delayed(const Duration(milliseconds: 500));
        result = await InstallerChannel.installApk(filePath);
      }
      if (context.mounted) {
        if (result.ok) {
          await showInstallerStatusDialog(
            context,
            tokens: tokens,
            title: 'Waiting for Android Installer',
            message:
                'Android ka official installer khul raha hai. Wahan '
                'Install confirm karo. Agar wahan Cancel dabao toh '
                'installation cancelled mani jayegi — yahan se dobara '
                'Install Now daba sakte ho.',
            icon: Icons.install_mobile,
          );
        } else {
          await showInstallerStatusDialog(
            context,
            tokens: tokens,
            title: 'Installation Failed',
            message: switch (result.reason) {
              'invalid_apk' =>
                'Ye file asal APK nahi hai ya adhoori hai, isliye '
                    'installer nahi khula. Dobara Download karo.',
              'missing' => 'APK file nahi mili. Dobara Download karo.',
              'no_installer' =>
                'Phone par package installer nahi mila. Settings mein '
                    'default installer check karo.',
              _ =>
                'Installer nahi khula (${result.reason}). App band '
                    'karke phir kholo aur Install dabao; phir bhi na '
                    'ho toh Dobara Download karo.',
            },
            icon: Icons.error_outline,
            buttonLabel: 'Dobara Download Karo',
            onButton: onRedownload,
            secondLabel: 'Baad Mein',
          );
        }
      }
      return result.ok;
    }
  } finally {
    manager.setInstallInProgress(false);
  }

  manager.pendingInstallPath = filePath;
  if (!context.mounted) return false;
  await showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: tokens.surface,
      shape: RoundedRectangleBorder(
        borderRadius: tokens.cardBorderRadius,
        side: BorderSide(color: tokens.border, width: tokens.borderWidth),
      ),
      title: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: tokens.accent.withValues(alpha: 0.16),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.shield_outlined, color: tokens.accent),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              'Install permission chahiye',
              style: TextStyle(fontWeight: FontWeight.w900),
            ),
          ),
        ],
      ),
      content: const Text(
        'Android settings mein Kadak Store ko "Install unknown apps" '
        'permission do. Wapas aate hi install khud shuru ho jayega. '
        'Install hamesha Android ke official dialog se hoga.',
      ),
      actions: [
        TextButton(
          onPressed: () {
            manager.pendingInstallPath = null;
            Navigator.of(context).pop();
          },
          child: const Text('Baad Mein'),
        ),
        FilledButton(
          onPressed: () async {
            Navigator.of(context).pop();
            final opened = await InstallerChannel.openInstallSettings();
            if (!opened && context.mounted) {
              _snack(
                context,
                'Settings nahi khuli. Phone Settings → Apps → Kadak Store '
                '→ Install unknown apps on karo, phir Install dabao.',
              );
            }
          },
          child: const Text('Settings Kholo'),
        ),
      ],
    ),
  );
  return false;
}

/// App resume par pending install recheck — shell mein ek baar lagta hai.
class InstallResumeWatcher extends ConsumerStatefulWidget {
  const InstallResumeWatcher({super.key, required this.child});
  final Widget child;

  @override
  ConsumerState<InstallResumeWatcher> createState() =>
      _InstallResumeWatcherState();
}

class _InstallResumeWatcherState extends ConsumerState<InstallResumeWatcher>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) async {
    if (state != AppLifecycleState.resumed) return;
    final manager = ref.read(downloadManagerProvider);
    final pending = manager.pendingInstallPath;
    if (pending == null || manager.installInProgress) return;
    if (!DownloadManager.apkFileReady(pending)) {
      manager.pendingInstallPath = null;
      if (mounted) {
        _snack(context, 'APK file nahi mili. Dobara download karo.');
      }
      return;
    }
    if (await InstallerChannel.canInstall()) {
      manager.pendingInstallPath = null;
      manager.setInstallInProgress(true);
      try {
        final result = await InstallerChannel.installApk(pending);
        if (!result.ok && mounted) {
          _snack(
            context,
            result.reason == 'invalid_apk'
                ? 'Ye file asal APK nahi hai. Dobara Download karo.'
                : 'Installer nahi khula (${result.reason}). '
                      'Install button phir dabao.',
          );
        }
      } finally {
        manager.setInstallInProgress(false);
      }
    }
    // Denied: pending rehta hai, Install dabane par dialog phir aayega.
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
