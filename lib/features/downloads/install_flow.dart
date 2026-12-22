import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../design_system/tokens/kadak_tokens.dart';
import '../../shared/providers/app_providers.dart';
import 'download_manager.dart';

/// Install permission flow — settings se wapas aane par recheck,
/// granted ho toh pending install khud continue.
Future<void> installWithPermission(
  BuildContext context,
  WidgetRef ref, {
  required KadakTokens tokens,
  required String filePath,
}) async {
  final manager = ref.read(downloadManagerProvider);
  if (await InstallerChannel.canInstall()) {
    await InstallerChannel.installApk(filePath);
    return;
  }
  manager.pendingInstallPath = filePath;
  if (!context.mounted) return;
  await showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: tokens.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: const Text(
        'Install permission chahiye',
        style: TextStyle(fontWeight: FontWeight.w800),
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
            await InstallerChannel.openInstallSettings();
          },
          child: const Text('Settings Kholo'),
        ),
      ],
    ),
  );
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
    if (pending == null) return;
    if (await InstallerChannel.canInstall()) {
      manager.pendingInstallPath = null;
      await InstallerChannel.installApk(pending);
    }
    // Denied: pending rehta hai, Install dabane par dialog phir aayega.
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
