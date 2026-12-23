import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/utilities/format.dart';
import '../../design_system/components/state_views.dart';
import '../../design_system/tokens/kadak_tokens.dart';
import '../../shared/models/catalog_app.dart';
import '../../shared/providers/app_providers.dart';
import '../../shared/widgets/app_icon.dart';
import '../downloads/download_experience.dart';
import '../downloads/download_manager.dart';
import '../downloads/install_flow.dart';
import '../downloads/installed_apps.dart';

/// Play Store / App Store style details — sirf asal catalog data,
/// fake rating/download/review kabhi nahi. Theme tokens se rang.
class AppDetailsScreen extends ConsumerStatefulWidget {
  const AppDetailsScreen({super.key, required this.slug});

  final String slug;

  @override
  ConsumerState<AppDetailsScreen> createState() => _AppDetailsScreenState();
}

class _AppDetailsScreenState extends ConsumerState<AppDetailsScreen> {
  final _detailsKey = GlobalKey();
  final _screenshotsKey = GlobalKey();
  final _reviewsKey = GlobalKey();
  final _relatedKey = GlobalKey();
  String _tab = 'Details';

  String get slug => widget.slug;

  Future<void> _goToTab(String tab, GlobalKey? key, String missing) async {
    setState(() => _tab = tab);
    final ctx = key?.currentContext;
    if (ctx == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(missing)));
      return;
    }
    await Scrollable.ensureVisible(
      ctx,
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeInOutCubic,
      alignment: 0.05,
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ref.watch(themeProvider);
    final catalogAsync = ref.watch(catalogProvider);
    final bookmarks = ref.watch(bookmarksProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('App Details'),
        actions: [
          IconButton(
            tooltip: 'Share',
            icon: const Icon(Icons.share_outlined),
            onPressed: () => _share(context, catalogAsync.valueOrNull),
          ),
          PopupMenuButton<String>(
            tooltip: 'More',
            onSelected: (v) => _menu(context, ref, v, catalogAsync.valueOrNull),
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'official',
                child: Text('Official Source Kholo'),
              ),
              PopupMenuItem(value: 'copy', child: Text('Link Copy Karo')),
              PopupMenuItem(value: 'bookmark', child: Text('Bookmark On/Off')),
            ],
          ),
        ],
      ),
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
          final developerApps = catalog.apps
              .where(
                (a) =>
                    a.slug != app.slug &&
                    a.developerLabel == app.developerLabel,
              )
              .take(10)
              .toList();
          final related = catalog.apps
              .where((a) => a.slug != app.slug && a.category == app.category)
              .take(10)
              .toList();
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            children: [
              _Header(app: app, tokens: tokens, saved: saved),
              const SizedBox(height: 18),
              _Stats(app: app, tokens: tokens),
              const SizedBox(height: 18),
              _DownloadPanel(app: app, tokens: tokens),
              const SizedBox(height: 20),
              _DetailsTabs(
                tokens: tokens,
                selected: _tab,
                onSelected: (tab) => switch (tab) {
                  'Screenshots' => _goToTab(
                    tab,
                    app.screenshots.isEmpty ? null : _screenshotsKey,
                    'Is app ke screenshots catalog mein nahi hain.',
                  ),
                  'Reviews' => _goToTab(tab, _reviewsKey, ''),
                  'Related' => _goToTab(
                    tab,
                    related.isEmpty && developerApps.isEmpty
                        ? null
                        : _relatedKey,
                    'Related apps catalog mein nahi mile.',
                  ),
                  _ => _goToTab(tab, _detailsKey, ''),
                },
              ),
              if (app.screenshots.isNotEmpty) ...[
                const SizedBox(height: 26),
                KeyedSubtree(
                  key: _screenshotsKey,
                  child: _SectionTitle('Screenshots', tokens),
                ),
                const SizedBox(height: 12),
                _Screenshots(app: app, tokens: tokens),
              ],
              const SizedBox(height: 26),
              KeyedSubtree(
                key: _detailsKey,
                child: _SectionTitle('About this app', tokens),
              ),
              const SizedBox(height: 8),
              _About(app: app, tokens: tokens),
              if (app.whatsNew != null && app.whatsNew!.trim().isNotEmpty) ...[
                const SizedBox(height: 22),
                _WhatsNew(app: app, tokens: tokens),
              ],
              if (_features(app).isNotEmpty) ...[
                const SizedBox(height: 22),
                _SectionTitle('Features', tokens),
                const SizedBox(height: 12),
                _Features(app: app, tokens: tokens),
              ],
              if (app.guide.isNotEmpty) ...[
                const SizedBox(height: 22),
                _SectionTitle('Kaise Use Karein', tokens),
                const SizedBox(height: 8),
                for (var i = 0; i < app.guide.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      '${i + 1}. ${app.guide[i]}',
                      style: TextStyle(color: tokens.textPrimary, height: 1.45),
                    ),
                  ),
              ],
              const SizedBox(height: 22),
              KeyedSubtree(
                key: _reviewsKey,
                child: _SectionTitle('Reviews', tokens),
              ),
              const SizedBox(height: 10),
              _Reviews(app: app, tokens: tokens),
              if (developerApps.isNotEmpty) ...[
                const SizedBox(height: 26),
                KeyedSubtree(
                  key: _relatedKey,
                  child: _SectionTitle('More Apps by This Developer', tokens),
                ),
                const SizedBox(height: 12),
                _AppCarousel(apps: developerApps, tokens: tokens),
              ],
              if (related.isNotEmpty) ...[
                const SizedBox(height: 26),
                KeyedSubtree(
                  key: developerApps.isEmpty ? _relatedKey : null,
                  child: _SectionTitle('Similar Apps', tokens),
                ),
                const SizedBox(height: 12),
                _AppCarousel(apps: related, tokens: tokens),
              ],
              const SizedBox(height: 26),
              _SectionTitle('Source / Credits', tokens),
              const SizedBox(height: 8),
              Text(
                'Ye app uske asal developer ka hai. Kadak Store sirf '
                'official source se jodta hai — koi fake rating ya count nahi.',
                style: TextStyle(color: tokens.textSecondary, height: 1.45),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () =>
                    _open(app.link.isNotEmpty ? app.link : app.downloadUrl),
                icon: const Icon(Icons.open_in_new),
                label: const Text('Official Source Kholo'),
              ),
            ],
          );
        },
      ),
      bottomNavigationBar: catalogAsync.maybeWhen(
        data: (catalog) {
          final matches = catalog.apps.where((a) => a.slug == slug);
          if (matches.isEmpty) return null;
          return _BottomBar(app: matches.first, tokens: tokens);
        },
        orElse: () => null,
      ),
    );
  }

  CatalogApp? _app(Catalog? catalog) {
    if (catalog == null) return null;
    final m = catalog.apps.where((a) => a.slug == slug);
    return m.isEmpty ? null : m.first;
  }

  Future<void> _share(BuildContext context, Catalog? catalog) async {
    final app = _app(catalog);
    if (app == null) return;
    await Clipboard.setData(
      ClipboardData(text: '${app.name} — Kadak Store\n${app.link}'),
    );
    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Share link copy ho gaya')));
    }
  }

  void _menu(
    BuildContext context,
    WidgetRef ref,
    String value,
    Catalog? catalog,
  ) {
    final app = _app(catalog);
    if (app == null) return;
    switch (value) {
      case 'official':
        _open(app.link.isNotEmpty ? app.link : app.downloadUrl);
      case 'copy':
        _share(context, catalog);
      case 'bookmark':
        ref.read(bookmarksProvider.notifier).toggle(app.slug);
    }
  }
}

Future<void> _open(String url) async {
  final uri = Uri.tryParse(url);
  if (uri == null || uri.scheme != 'https') return;
  await launchUrl(uri, mode: LaunchMode.externalApplication);
}

List<String> _features(CatalogApp app) {
  if (app.features.isNotEmpty) return app.features;
  // Sirf metadata se pakki baatein — andaza nahi.
  return [
    if (app.repo != null) 'Open Source',
    'Free',
    if (app.isPc && app.isAndroid) 'Cross Platform',
    if (app.pcOnly) 'PC Software',
  ];
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title, this.tokens);
  final String title;
  final KadakTokens tokens;
  @override
  Widget build(BuildContext context) => Text(
    title,
    style: TextStyle(
      color: tokens.textPrimary,
      fontSize: 19,
      fontWeight: FontWeight.w900,
      fontFamily: tokens.headingFontFamily,
    ),
  );
}

class _Header extends ConsumerWidget {
  const _Header({required this.app, required this.tokens, required this.saved});
  final CatalogApp app;
  final KadakTokens tokens;
  final bool saved;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reduceMotion = ref.watch(settingsProvider).reduceMotion;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TweenAnimationBuilder<double>(
          tween: Tween(begin: reduceMotion ? 1 : 0.85, end: 1),
          duration: reduceMotion
              ? Duration.zero
              : const Duration(milliseconds: 350),
          curve: Curves.easeOutBack,
          builder: (_, scale, child) =>
              Transform.scale(scale: scale, child: child),
          child: AppIcon(app: app, tokens: tokens, size: 88),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                app.name,
                style: TextStyle(
                  color: tokens.textPrimary,
                  fontSize: 24,
                  height: 1.15,
                  fontWeight: FontWeight.w900,
                  fontFamily: tokens.headingFontFamily,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                app.tag.isEmpty ? app.category : app.tag,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: tokens.textSecondary, fontSize: 13.5),
              ),
              const SizedBox(height: 2),
              Text(
                app.developerLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: tokens.textSecondary,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 9),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  _Chip(
                    app.platformLabel.toUpperCase(),
                    tokens,
                    filled: true,
                    icon: app.pcOnly ? Icons.computer : Icons.android,
                  ),
                  if (app.repo != null)
                    _Chip('Open Source', tokens, icon: Icons.code),
                  _Chip(app.category, tokens),
                  if (app.latestVersion != null)
                    _Chip('v${app.latestVersion}', tokens),
                ],
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: saved ? 'Bookmark hatao' : 'Bookmark karo',
          icon: Icon(
            saved ? Icons.bookmark : Icons.bookmark_border,
            color: saved ? tokens.accent : tokens.textSecondary,
          ),
          onPressed: () =>
              ref.read(bookmarksProvider.notifier).toggle(app.slug),
        ),
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip(this.label, this.tokens, {this.filled = false, this.icon});
  final String label;
  final KadakTokens tokens;
  final bool filled;
  final IconData? icon;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: filled ? tokens.accent : tokens.surfaceRaised,
      borderRadius: BorderRadius.circular(999),
      border: Border.all(color: filled ? tokens.accent : tokens.border),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 14, color: filled ? tokens.onAccent : tokens.accent),
          const SizedBox(width: 5),
        ],
        Text(
          label,
          style: TextStyle(
            color: filled ? tokens.onAccent : tokens.textSecondary,
            fontSize: 11.5,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    ),
  );
}

class _DetailsTabs extends StatelessWidget {
  const _DetailsTabs({
    required this.tokens,
    required this.selected,
    required this.onSelected,
  });
  final KadakTokens tokens;
  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    const tabs = ['Details', 'Screenshots', 'Reviews', 'Related'];
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: tabs.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (_, i) {
          final tab = tabs[i];
          final active = tab == selected;
          return ChoiceChip(
            label: Text(tab),
            selected: active,
            showCheckmark: false,
            onSelected: (_) => onSelected(tab),
            selectedColor: tokens.accent.withValues(alpha: 0.18),
            backgroundColor: tokens.cardColor,
            side: BorderSide(
              color: active ? tokens.accent : tokens.border,
              width: active ? 1.6 : 1,
            ),
            labelStyle: TextStyle(
              color: active ? tokens.accent : tokens.textPrimary,
              fontWeight: FontWeight.w800,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          );
        },
      ),
    );
  }
}

class _WhatsNew extends StatelessWidget {
  const _WhatsNew({required this.app, required this.tokens});
  final CatalogApp app;
  final KadakTokens tokens;

  @override
  Widget build(BuildContext context) {
    final lines = app.whatsNew!
        .split(RegExp(r'[\n•]'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: tokens.cardColor,
        borderRadius: tokens.cardBorderRadius,
        border: Border.all(color: tokens.border, width: tokens.borderWidth),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "What's New",
            style: TextStyle(
              color: tokens.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w900,
              fontFamily: tokens.headingFontFamily,
            ),
          ),
          if (app.latestVersion != null || app.updatedAt != null) ...[
            const SizedBox(height: 3),
            Text(
              [
                if (app.latestVersion != null) 'v${app.latestVersion}',
                if (app.updatedAt != null) app.updatedAt!,
              ].join('  •  '),
              style: TextStyle(color: tokens.textMuted, fontSize: 12.5),
            ),
          ],
          const SizedBox(height: 10),
          for (final line in lines)
            Padding(
              padding: const EdgeInsets.only(bottom: 7),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.check, size: 18, color: tokens.accent),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      line,
                      style: TextStyle(color: tokens.textPrimary, height: 1.4),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

String _compactCount(int n) {
  if (n >= 1000000) {
    return '${(n / 1000000).toStringAsFixed(n % 1000000 == 0 ? 0 : 1)}M+';
  }
  if (n >= 1000) {
    return '${(n / 1000).toStringAsFixed(n % 1000 == 0 ? 0 : 1)}K';
  }
  return '$n';
}

class _Stats extends StatelessWidget {
  const _Stats({required this.app, required this.tokens});
  final CatalogApp app;
  final KadakTokens tokens;

  @override
  Widget build(BuildContext context) {
    final stats = <(IconData, String, String)>[
      if (app.rating != null)
        (
          Icons.star,
          app.rating!.toStringAsFixed(1),
          app.reviewCount != null
              ? '${_compactCount(app.reviewCount!)} Reviews'
              : 'Rating',
        ),
      if (app.downloadCount != null)
        (Icons.download, _compactCount(app.downloadCount!), 'Downloads'),
      if (app.apkSizeBytes != null)
        (Icons.storage_outlined, formatBytes(app.apkSizeBytes), 'APK Size'),
      if (app.ageRating != null)
        (Icons.family_restroom, app.ageRating!, 'Rated'),
      (
        Icons.update,
        app.updatedAt ?? (app.dateAdded.isEmpty ? '—' : app.dateAdded),
        app.updatedAt != null ? 'Updated' : 'Added',
      ),
      if (app.minAndroidVersion != null)
        (Icons.android, app.minAndroidVersion!, 'Android'),
      (Icons.devices_other, app.platformLabel, 'Platform'),
    ];
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(
        color: tokens.cardColor,
        borderRadius: tokens.cardBorderRadius,
        border: Border.all(color: tokens.border, width: tokens.borderWidth),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Row(
          children: [
            for (var i = 0; i < stats.length; i++) ...[
              if (i > 0) Container(width: 1, height: 38, color: tokens.border),
              SizedBox(
                width: 92,
                child: Column(
                  children: [
                    Icon(stats[i].$1, size: 17, color: tokens.accent),
                    const SizedBox(height: 4),
                    Text(
                      stats[i].$2,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: tokens.textPrimary,
                        fontWeight: FontWeight.w900,
                        fontSize: 13,
                      ),
                    ),
                    Text(
                      stats[i].$3,
                      style: TextStyle(color: tokens.textMuted, fontSize: 11),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Download panel — reference jaisa animated panel, saare states isi
/// screen par, My Apps mein wahi shared task sync rehta hai. Download
/// complete hote hi success popup (Install Now/Open File/Share).
class _DownloadPanel extends ConsumerStatefulWidget {
  const _DownloadPanel({required this.app, required this.tokens});
  final CatalogApp app;
  final KadakTokens tokens;

  @override
  ConsumerState<_DownloadPanel> createState() => _DownloadPanelState();
}

class _DownloadPanelState extends ConsumerState<_DownloadPanel> {
  DownloadStatus? _lastStatus;
  bool _popupShown = false;

  void _maybeShowComplete(DownloadTask? task, bool reduceMotion) {
    if (task == null) return;
    final was = _lastStatus;
    _lastStatus = task.status;
    if (task.status != DownloadStatus.completed) {
      _popupShown = false;
      return;
    }
    // Sirf asal transition par popup — screen dobara khulne par nahi.
    if (_popupShown || was == null || was == DownloadStatus.completed) {
      return;
    }
    _popupShown = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      showDownloadCompletePopup(
        context,
        task: task,
        tokens: widget.tokens,
        reduceMotion: reduceMotion,
        onInstall: () => installWithPermission(
          context,
          ref,
          tokens: widget.tokens,
          filePath: task.filePath,
          onRedownload: () =>
              ref.read(downloadManagerProvider).startApp(widget.app),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final app = widget.app;
    final tokens = widget.tokens;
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
            onPressed: () =>
                _open(app.link.isNotEmpty ? app.link : app.downloadUrl),
            icon: const Icon(Icons.open_in_new),
            label: const Text('Official Page Kholo'),
          ),
        ],
      );
    }
    final manager = ref.watch(downloadManagerProvider);
    final task = manager.taskFor(app.slug, version: app.latestVersion);
    final reduceMotion = ref.watch(settingsProvider).reduceMotion;
    _maybeShowComplete(task, reduceMotion);
    final installed = ref.watch(installedAppsProvider)[app.slug];
    if (installed == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ref.read(installedAppsProvider.notifier).check(app);
      });
    }
    if (installed?.installed == true) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.check_circle, color: tokens.success),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  installed!.version == null
                      ? 'Installed hai'
                      : 'Installed hai • v${installed.version}',
                  style: TextStyle(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w900,
                    fontSize: 16,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          InstalledActions(app: app),
        ],
      );
    }
    if (task == null || task.status == DownloadStatus.cancelled) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => manager.startApp(app),
                  icon: const Icon(Icons.download),
                  label: Text(
                    app.apkSizeBytes != null
                        ? 'Download APK (${formatBytes(app.apkSizeBytes)})'
                        : 'Download APK',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              PopupMenuButton<String>(
                tooltip: 'Download options',
                onSelected: (v) async {
                  if (v == 'official') {
                    await _open(
                      app.link.isNotEmpty ? app.link : app.downloadUrl,
                    );
                  } else if (v == 'copy' && context.mounted) {
                    await Clipboard.setData(
                      ClipboardData(text: app.downloadUrl),
                    );
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Download link copy ho gaya'),
                        ),
                      );
                    }
                  }
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(
                    value: 'official',
                    child: Text('Official Source Kholo'),
                  ),
                  PopupMenuItem(
                    value: 'copy',
                    child: Text('Download Link Copy Karo'),
                  ),
                ],
                child: Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: tokens.accent,
                    borderRadius: tokens.buttonBorderRadius,
                  ),
                  child: Icon(
                    Icons.keyboard_arrow_down,
                    color: tokens.onAccent,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            [
              formatBytes(app.apkSizeBytes),
              if (app.latestVersion != null) 'Version ${app.latestVersion}',
            ].join('  \u2022  '),
            textAlign: TextAlign.center,
            style: TextStyle(color: tokens.textMuted, fontSize: 12),
          ),
        ],
      );
    }
    return DownloadExperiencePanel(
      task: task,
      tokens: tokens,
      reduceMotion: reduceMotion,
      icon: AppIcon(app: app, tokens: tokens, size: 58),
      onInstall: () => installWithPermission(
        context,
        ref,
        tokens: tokens,
        filePath: task.filePath,
        onRedownload: () => manager.startApp(app, forceFresh: true),
      ),
      onRedownload: () => manager.startApp(app, forceFresh: true),
    );
  }
}

class _Screenshots extends StatelessWidget {
  const _Screenshots({required this.app, required this.tokens});
  final CatalogApp app;
  final KadakTokens tokens;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 300,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: app.screenshots.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (context, i) {
          final url = app.screenshots[i];
          return GestureDetector(
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => _ScreenshotViewer(
                  urls: app.screenshots,
                  initial: i,
                  tokens: tokens,
                ),
              ),
            ),
            child: ClipRRect(
              borderRadius: tokens.cardBorderRadius,
              child: CachedNetworkImage(
                imageUrl: url,
                width: 168,
                height: 300,
                fit: BoxFit.cover,
                placeholder: (_, _) => Container(
                  width: 168,
                  color: tokens.surfaceRaised,
                  child: const Center(child: CircularProgressIndicator()),
                ),
                errorWidget: (_, _, _) => Container(
                  width: 168,
                  color: tokens.surfaceRaised,
                  child: Icon(
                    Icons.broken_image_outlined,
                    color: tokens.textMuted,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ScreenshotViewer extends StatelessWidget {
  const _ScreenshotViewer({
    required this.urls,
    required this.initial,
    required this.tokens,
  });
  final List<String> urls;
  final int initial;
  final KadakTokens tokens;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text('Screenshot'),
      ),
      body: PageView.builder(
        controller: PageController(initialPage: initial),
        itemCount: urls.length,
        itemBuilder: (_, i) => InteractiveViewer(
          minScale: 1,
          maxScale: 5,
          child: Center(
            child: CachedNetworkImage(
              imageUrl: urls[i],
              fit: BoxFit.contain,
              placeholder: (_, _) =>
                  const Center(child: CircularProgressIndicator()),
              errorWidget: (_, _, _) => const Icon(
                Icons.broken_image_outlined,
                color: Colors.white54,
                size: 48,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _About extends StatefulWidget {
  const _About({required this.app, required this.tokens});
  final CatalogApp app;
  final KadakTokens tokens;
  @override
  State<_About> createState() => _AboutState();
}

class _AboutState extends State<_About> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final app = widget.app;
    final tokens = widget.tokens;
    final body = [
      app.description,
      if (app.limit.isNotEmpty) '\nSach Limit\n${app.limit}',
    ].join('\n');
    final long = body.length > 280;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AnimatedSize(
          duration: const Duration(milliseconds: 250),
          alignment: Alignment.topCenter,
          child: Text(
            body,
            maxLines: _expanded || !long ? null : 5,
            overflow: _expanded || !long
                ? TextOverflow.visible
                : TextOverflow.ellipsis,
            style: TextStyle(
              color: tokens.textPrimary,
              height: 1.5,
              fontSize: 15,
            ),
          ),
        ),
        if (long)
          TextButton(
            onPressed: () => setState(() => _expanded = !_expanded),
            child: Text(_expanded ? 'Read Less' : 'Read More'),
          ),
        const SizedBox(height: 6),
        _InfoRow('Developer', app.developerLabel, tokens),
        _InfoRow('Category', app.category, tokens),
        _InfoRow('Platform', app.platformLabel, tokens),
        if (app.latestVersion != null)
          _InfoRow('Version', app.latestVersion!, tokens),
        if (app.license != null) _InfoRow('License', app.license!, tokens),
        if (app.repo != null) _InfoRow('Source', app.repo!, tokens),
        Wrap(
          spacing: 8,
          children: [
            if (app.websiteUrl != null)
              TextButton.icon(
                onPressed: () => _open(app.websiteUrl!),
                icon: const Icon(Icons.language, size: 17),
                label: const Text('Website'),
              ),
            if (app.privacyUrl != null)
              TextButton.icon(
                onPressed: () => _open(app.privacyUrl!),
                icon: const Icon(Icons.privacy_tip_outlined, size: 17),
                label: const Text('Privacy Policy'),
              ),
          ],
        ),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow(this.label, this.value, this.tokens);
  final String label;
  final String value;
  final KadakTokens tokens;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 96,
          child: Text(
            label,
            style: TextStyle(color: tokens.textMuted, fontSize: 13),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              color: tokens.textPrimary,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    ),
  );
}

class _Features extends StatelessWidget {
  const _Features({required this.app, required this.tokens});
  final CatalogApp app;
  final KadakTokens tokens;

  IconData _icon(String f) {
    final s = f.toLowerCase();
    if (s.contains('open')) return Icons.code;
    if (s.contains('free')) return Icons.money_off;
    if (s.contains('offline')) return Icons.cloud_off_outlined;
    if (s.contains('privacy')) return Icons.shield_outlined;
    if (s.contains('light')) return Icons.air;
    if (s.contains('cross') || s.contains('pc')) return Icons.devices_other;
    return Icons.check_circle_outline;
  }

  @override
  Widget build(BuildContext context) {
    final features = _features(app);
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        for (final f in features)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: tokens.cardColor,
              borderRadius: tokens.cardBorderRadius,
              border: Border.all(color: tokens.border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(_icon(f), size: 19, color: tokens.accent),
                const SizedBox(width: 8),
                Text(
                  f,
                  style: TextStyle(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _Reviews extends StatelessWidget {
  const _Reviews({required this.app, required this.tokens});
  final CatalogApp app;
  final KadakTokens tokens;

  @override
  Widget build(BuildContext context) {
    // Asal review data catalog mein nahi — fake review kabhi nahi.
    if (app.rating == null) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: tokens.cardColor,
          borderRadius: tokens.cardBorderRadius,
          border: Border.all(color: tokens.border),
        ),
        child: Column(
          children: [
            Icon(Icons.rate_review_outlined, color: tokens.textMuted, size: 30),
            const SizedBox(height: 10),
            Text(
              'No reviews yet. Be the first to share your experience.',
              textAlign: TextAlign.center,
              style: TextStyle(color: tokens.textSecondary, height: 1.4),
            ),
          ],
        ),
      );
    }
    return Row(
      children: [
        Text(
          app.rating!.toStringAsFixed(1),
          style: TextStyle(
            color: tokens.textPrimary,
            fontSize: 40,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(width: 14),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                for (var i = 1; i <= 5; i++)
                  Icon(
                    i <= app.rating!.round() ? Icons.star : Icons.star_border,
                    size: 19,
                    color: tokens.accent,
                  ),
              ],
            ),
            if (app.reviewCount != null)
              Text(
                '${app.reviewCount} reviews',
                style: TextStyle(color: tokens.textSecondary),
              ),
          ],
        ),
      ],
    );
  }
}

class _AppCarousel extends StatelessWidget {
  const _AppCarousel({required this.apps, required this.tokens});
  final List<CatalogApp> apps;
  final KadakTokens tokens;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 150,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: apps.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (context, i) {
          final app = apps[i];
          return InkWell(
            borderRadius: tokens.cardBorderRadius,
            onTap: () => context.push('/app/${app.slug}'),
            child: Container(
              width: 112,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: tokens.cardColor,
                borderRadius: tokens.cardBorderRadius,
                border: Border.all(color: tokens.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppIcon(app: app, tokens: tokens, size: 52),
                  const SizedBox(height: 9),
                  Text(
                    app.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: tokens.textPrimary,
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                      height: 1.2,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${app.category} • ${app.platformLabel}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: tokens.textMuted, fontSize: 11),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _BottomBar extends ConsumerWidget {
  const _BottomBar({required this.app, required this.tokens});
  final CatalogApp app;
  final KadakTokens tokens;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saved = ref.watch(bookmarksProvider).contains(app.slug);
    final manager = ref.watch(downloadManagerProvider);
    final task = manager.taskFor(app.slug, version: app.latestVersion);
    final installed = ref.watch(installedAppsProvider)[app.slug];
    final String label;
    final VoidCallback? action;
    if (app.pcOnly || !app.hasDirectApk) {
      label = app.pcOnly ? 'Available on PC' : 'Official Page';
      action = () => _open(app.link.isNotEmpty ? app.link : app.downloadUrl);
    } else if (installed?.installed == true) {
      label = 'Open';
      action = () => ref.read(installedAppsProvider.notifier).open(app);
    } else if (task?.status == DownloadStatus.completed) {
      label = 'Install Now';
      action = () => installWithPermission(
        context,
        ref,
        tokens: tokens,
        filePath: task!.filePath,
        onRedownload: () => manager.startApp(app, forceFresh: true),
      );
    } else if (task?.status == DownloadStatus.downloading ||
        task?.status == DownloadStatus.preparing) {
      label = task!.fraction != null
          ? 'Downloading ${(task.fraction! * 100).toStringAsFixed(0)}%'
          : 'Downloading…';
      action = null;
    } else if (task?.status == DownloadStatus.paused) {
      label = 'Resume Download';
      action = () => manager.resume(task!);
    } else if (task?.status == DownloadStatus.failed) {
      label = 'Retry Download';
      action = () => manager.retry(task!);
    } else {
      label = 'Download APK';
      action = () => manager.startApp(app);
    }
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
        decoration: BoxDecoration(
          color: tokens.surface,
          border: Border(top: BorderSide(color: tokens.border)),
        ),
        child: Row(
          children: [
            IconButton(
              tooltip: 'Bookmark',
              icon: Icon(saved ? Icons.bookmark : Icons.bookmark_border),
              color: saved ? tokens.accent : tokens.textSecondary,
              onPressed: () =>
                  ref.read(bookmarksProvider.notifier).toggle(app.slug),
            ),
            IconButton(
              tooltip: 'Share',
              icon: const Icon(Icons.share_outlined),
              color: tokens.textSecondary,
              onPressed: () async {
                await Clipboard.setData(
                  ClipboardData(text: '${app.name} — Kadak Store\n${app.link}'),
                );
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Share link copy ho gaya')),
                  );
                }
              },
            ),
            const SizedBox(width: 8),
            Expanded(
              child: FilledButton(onPressed: action, child: Text(label)),
            ),
          ],
        ),
      ),
    );
  }
}
