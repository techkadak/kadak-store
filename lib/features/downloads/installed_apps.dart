import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/models/catalog_app.dart';
import '../../shared/providers/app_providers.dart';
import 'download_manager.dart';

/// Asal installed state — PackageManager se. Fake status kabhi nahi:
/// package pata na ho toh state unknown rehta hai, installed nahi.
class InstalledAppState {
  const InstalledAppState({
    required this.packageName,
    required this.installed,
    this.version,
    this.launchable = false,
  });

  final String packageName;
  final bool installed;
  final String? version;
  final bool launchable;

  String get actionLabel => installed ? 'Open' : 'Install';
}

class InstalledAppsNotifier
    extends StateNotifier<Map<String, InstalledAppState>>
    with WidgetsBindingObserver {
  InstalledAppsNotifier(this._ref) : super(const {}) {
    WidgetsBinding.instance.addObserver(this);
  }

  final Ref _ref;
  final _knownApps = <String, CatalogApp>{};

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Installer/uninstaller se wapas aate hi asal status refresh —
    // uninstall ke baad button khud Install par wapas aata hai.
    if (state == AppLifecycleState.resumed) refreshKnown();
  }

  Future<void> refreshKnown() async {
    for (final app in _knownApps.values.toList()) {
      await check(app, force: true);
    }
  }

  Future<InstalledAppState?> check(CatalogApp app, {bool force = false}) async {
    _knownApps[app.slug] = app;
    if (!force && state.containsKey(app.slug)) return state[app.slug];
    final packageName = await _resolvePackage(app);
    if (packageName == null || packageName.isEmpty) return null;
    final result = await InstallerChannel.installedState(packageName);
    if (result == null) return null;
    final next = InstalledAppState(
      packageName: packageName,
      installed: result.installed,
      version: result.version,
      launchable: result.launchable,
    );
    state = {...state, app.slug: next};
    return next;
  }

  Future<String?> _resolvePackage(CatalogApp app) async {
    if (app.packageName != null && app.packageName!.isNotEmpty) {
      return app.packageName;
    }
    final prefs = await _ref.read(preferencesProvider.future);
    final saved = prefs.packageMap[app.slug];
    if (saved != null && saved.isNotEmpty) return saved;
    // Catalog mein packageName aksar null hai — downloaded APK ke
    // archive se asal package padho aur save karo.
    final manager = _ref.read(downloadManagerProvider);
    final task = manager.taskFor(app.slug, version: app.latestVersion);
    if (task != null && task.filePath != null) {
      final fromApk = await InstallerChannel.apkPackage(task.filePath!);
      if (fromApk != null && fromApk.isNotEmpty) {
        await prefs.setPackageFor(app.slug, fromApk);
        return fromApk;
      }
    }
    return null;
  }

  Future<bool> open(CatalogApp app) async {
    final current = await check(app, force: true);
    if (current == null || !current.installed) return false;
    return InstallerChannel.openApp(current.packageName);
  }

  Future<bool> uninstall(CatalogApp app) async {
    final current = await check(app, force: true);
    if (current == null || !current.installed) return false;
    final opened = await InstallerChannel.uninstallApp(current.packageName);
    // Android uninstall dialog ke baad resume par refresh hoga;
    // turant bhi ek check taaki state purana na rahe.
    if (opened) {
      Future<void>.delayed(const Duration(seconds: 2), () {
        check(app, force: true);
      });
    }
    return opened;
  }
}

final installedAppsProvider =
    StateNotifierProvider<
      InstalledAppsNotifier,
      Map<String, InstalledAppState>
    >((ref) => InstalledAppsNotifier(ref));

/// Open / Uninstall button row — installed app ke liye Play Store style.
class InstalledActions extends ConsumerWidget {
  const InstalledActions({super.key, required this.app, this.compact = false});

  final CatalogApp app;
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () async {
              final ok = await ref
                  .read(installedAppsProvider.notifier)
                  .uninstall(app);
              if (!ok && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Uninstall nahi khula, dobara try karo.'),
                  ),
                );
              }
            },
            icon: const Icon(Icons.delete_outline),
            label: const Text('Uninstall'),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: FilledButton.icon(
            onPressed: () async {
              final ok = await ref
                  .read(installedAppsProvider.notifier)
                  .open(app);
              if (!ok && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('App nahi khula, dobara try karo.'),
                  ),
                );
              }
            },
            icon: const Icon(Icons.open_in_new),
            label: const Text('Open'),
          ),
        ),
      ],
    );
  }
}
