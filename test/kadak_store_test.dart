import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kadak_store/app/configuration/app_config.dart';
import 'package:kadak_store/core/animations/animations.dart';
import 'package:kadak_store/design_system/themes/kadak_themes.dart';
import 'package:kadak_store/design_system/themes/theme_builder.dart';
import 'package:kadak_store/design_system/tokens/kadak_tokens.dart';
import 'package:kadak_store/features/downloads/download_manager.dart';
import 'package:kadak_store/features/downloads/update_service.dart';
import 'package:kadak_store/shared/models/catalog_app.dart';
import 'package:kadak_store/shared/widgets/effects/kadak_effects.dart';

CatalogApp _app(
  String slug, {
  bool trending = false,
  bool apk = false,
  String dateAdded = '2026-12-22',
}) => CatalogApp(
  slug: slug,
  name: slug,
  category: 'Utilities',
  tag: 'tag',
  description: 'desc',
  limit: 'limit',
  guide: const ['step'],
  iconUrl: null,
  emoji: '📱',
  dateAdded: dateAdded,
  trending: trending,
  link: 'https://example.com',
  repo: null,
  apkUrl: apk ? 'https://example.com/app.apk' : null,
  apkSizeBytes: apk ? 1000 : null,
  latestVersion: '1.0.0',
);

void main() {
  test('Logo aur artwork assets asal file mein hain', () {
    final assets = [
      KadakAssets.logo,
      KadakAssets.followInstagram,
      KadakAssets.subscribeYoutube,
      KadakAssets.hero,
      KadakAssets.animeBackground,
      KadakAssets.emptyState,
      KadakAssets.updateRobot,
      for (var i = 1; i <= 7; i++) KadakAssets.character(i),
      for (var i = 1; i <= 9; i++) KadakAssets.themeBackground(i),
      for (var i = 1; i <= 12; i++) KadakAssets.wallpaper(i),
      for (var i = 1; i <= 3; i++) KadakAssets.member(i),
    ];
    for (final asset in assets) {
      expect(File(asset).existsSync(), isTrue, reason: asset);
      expect(File(asset).lengthSync(), greaterThan(1000), reason: asset);
    }
  });

  test('27 themes, Neon Lime default hai', () {
    expect(KadakThemes.all.length, 27);
    expect(KadakThemes.completeUiThemes.length, 18);
    expect(KadakThemes.classicThemes.length, 9);
    final def = KadakThemes.byId('neon-lime');
    expect(def.name, 'Neon Lime');
    expect(def.accent, const Color(0xFFB6FF00));
    expect(KadakThemes.byId('galat-id').id, 'neon-lime');
    for (final id in [
      'retro-pixel-sunset',
      'liquid-glass-blue',
      'rainbow-neon',
      'ninja-orange',
      'pirate-blue',
      'cursed-purple',
      'titan-red',
    ]) {
      expect(KadakThemes.byId(id).completeUi, isTrue, reason: id);
    }
  });

  test('10 complete themes — har ek ki alag UI identity hai', () {
    final ids = KadakThemes.all.map((t) => t.id).toSet();
    expect(ids.length, KadakThemes.all.length);
    final identities = KadakThemes.completeUiThemes
        .map(
          (t) =>
              '${t.backgroundEffect}/${t.navStyle}/${t.shapeStyle}/'
              '${t.cardRadius}/${t.buttonRadius}/${t.hardShadow}',
        )
        .toSet();
    expect(identities.length, greaterThanOrEqualTo(10));
    for (final t in KadakThemes.completeUiThemes) {
      expect(t.completeUi, isTrue, reason: t.id);
      expect(t.description, isNotEmpty, reason: t.id);
      // Text aur background mein padhne layak farq.
      final diff =
          (t.textPrimary.computeLuminance() - t.background.computeLuminance())
              .abs();
      expect(diff, greaterThan(0.25), reason: t.id);
      final theme = buildKadakTheme(t, 'Sora');
      expect(theme.scaffoldBackgroundColor, Colors.transparent);
      expect(theme.cardTheme.shape, isNotNull);
    }
  });

  test('5-5 style options — download, nav, headline', () {
    expect(KadakDownloadStyle.values.length, 5);
    expect(KadakHeadlineStyle.values.length, 12);
    // Theme default + 6 nav variants.
    expect(KadakNavChoice.values.length, 7);
    expect(KadakDownloadStyle.byId('rocket'), KadakDownloadStyle.rocket);
    expect(KadakDownloadStyle.byId('galat'), KadakDownloadStyle.cube3d);
    expect(KadakNavChoice.byId('cyberpunk'), KadakNavChoice.cyberpunk);
    // Purani saved choice naye variant par map hoti hai.
    expect(KadakNavChoice.byId('glassDock'), KadakNavChoice.liquidGlass);
    expect(KadakHeadlineStyle.byId('marker'), KadakHeadlineStyle.marker);
    // 10 reference videos + 10 effects library = 20 card styles.
    expect(KadakCardAnimationStyle.values.length, 20);
    expect(
      KadakCardAnimationStyle.byId('neonTrace'),
      KadakCardAnimationStyle.neonTrace,
    );
    expect(
      KadakCardAnimationStyle.byId('galat'),
      KadakCardAnimationStyle.stackSwipe,
    );
  });

  test('Effects library — 1200 se zyada variants, sab unique', () {
    expect(KadakEffectRegistry.count, greaterThanOrEqualTo(1200));
    expect(
      KadakEffectRegistry.all.map((e) => e.id).toSet().length,
      KadakEffectRegistry.count,
    );
    for (final category in KadakEffectCategory.values) {
      expect(
        KadakEffectRegistry.byCategory(category).length,
        KadakMotionPrimitive.values.length * KadakEffectDirection.values.length,
      );
    }
    expect(
      KadakEffectRegistry.variantFor(KadakEffectCategory.card, 5),
      KadakEffectRegistry.variantFor(KadakEffectCategory.card, 5),
    );
  });

  test('Platform — PC asal field se, APK wala Android', () {
    final catalog = Catalog.fromJson({
      'generatedAt': '2026-12-23',
      'apps': [
        {
          'slug': 'pc-tool',
          'name': 'PC Tool',
          'category': 'Utilities',
          'tag': 'Windows tool',
          'description': 'Desc',
          'limit': '',
          'guide': <String>[],
          'iconUrl': null,
          'emoji': '🖥️',
          'dateAdded': '2026-12-23',
          'trending': false,
          'link': 'https://example.com/pc',
          'repo': null,
          'apkUrl': null,
          'apkSizeBytes': null,
          'latestVersion': null,
          'platform': 'windows',
        },
        {
          'slug': 'droid',
          'name': 'Droid',
          'category': 'Utilities',
          'tag': 'tag',
          'description': 'Desc',
          'limit': '',
          'guide': <String>[],
          'iconUrl': null,
          'emoji': '📱',
          'dateAdded': '2026-12-23',
          'trending': false,
          'link': 'https://example.com',
          'repo': null,
          'apkUrl': 'https://example.com/app.apk',
          'apkSizeBytes': 1000,
          'latestVersion': '1.0.0',
        },
      ],
    });
    expect(catalog.pcApps.map((a) => a.slug), ['pc-tool']);
    expect(catalog.pcApps.first.pcOnly, isTrue);
    expect(catalog.androidApps.map((a) => a.slug), ['droid']);
  });

  test('Catalog parse — fake field nahi banta', () {
    final catalog = Catalog.fromJson({
      'generatedAt': '2026-12-22',
      'apps': [
        {
          'slug': 'demo',
          'name': 'Demo App',
          'category': 'Utilities',
          'tag': 'Test',
          'description': 'Desc',
          'limit': '',
          'guide': ['Step 1'],
          'iconUrl': null,
          'emoji': '📱',
          'dateAdded': '2026-12-22',
          'trending': false,
          'link': 'https://example.com',
          'repo': null,
          'apkUrl': null,
          'apkSizeBytes': null,
          'latestVersion': null,
        },
      ],
    });
    expect(catalog.apps.length, 1);
    expect(catalog.apps.first.hasDirectApk, isFalse);
    expect(catalog.todaysPick?.slug, 'demo');
  });

  test('Timeline half-open boundary — start par 0, end par 1', () {
    const track = TimelineTrack(
      id: 'logo',
      start: Duration(milliseconds: 650),
      end: Duration(milliseconds: 1350),
      curve: Curves.linear,
    );
    expect(track.progressAt(const Duration(milliseconds: 649)), 0.0);
    expect(track.progressAt(const Duration(milliseconds: 650)), 0.0);
    expect(track.progressAt(const Duration(milliseconds: 1000)), 0.5);
    expect(track.progressAt(const Duration(milliseconds: 1350)), 1.0);
    expect(track.progressAt(const Duration(milliseconds: 1351)), 1.0);
    expect(track.isActiveAt(const Duration(milliseconds: 650)), isTrue);
    expect(track.isActiveAt(const Duration(milliseconds: 1350)), isFalse);
  });

  test('Timeline boundary points 199/200/201 aur 2849/2850/2851', () {
    const glow = TimelineTrack(
      id: 'glow',
      start: Duration(milliseconds: 200),
      end: Duration(milliseconds: 600),
      curve: Curves.linear,
    );
    expect(glow.progressAt(const Duration(milliseconds: 199)), 0.0);
    expect(glow.progressAt(const Duration(milliseconds: 200)), 0.0);
    expect(glow.progressAt(const Duration(milliseconds: 201)), greaterThan(0));
    const transition = TimelineTrack(
      id: 'transition',
      start: Duration(milliseconds: 2850),
      end: Duration(milliseconds: 3500),
      curve: Curves.linear,
    );
    expect(transition.progressAt(const Duration(milliseconds: 2849)), 0.0);
    expect(transition.progressAt(const Duration(milliseconds: 2850)), 0.0);
    expect(
      transition.progressAt(const Duration(milliseconds: 2851)),
      greaterThan(0),
    );
  });

  test('Timeline validation — duplicate id aur galat range fail', () {
    final seq = TimelineSequence(
      duration: const Duration(milliseconds: 3500),
      tracks: const [
        TimelineTrack(
          id: 'a',
          start: Duration.zero,
          end: Duration(milliseconds: 200),
        ),
      ],
    );
    expect(
      () => seq.add(
        const TimelineTrack(
          id: 'a',
          start: Duration.zero,
          end: Duration(milliseconds: 100),
        ),
      ),
      throwsArgumentError,
    );
    expect(
      () => seq.add(
        const TimelineTrack(
          id: 'b',
          start: Duration(milliseconds: 3000),
          end: Duration(milliseconds: 4000),
        ),
      ),
      throwsArgumentError,
    );
  });

  test('Ranking asal signals se, movement snapshot se', () {
    final catalog = Catalog(
      generatedAt: '2026-12-22',
      apps: [
        _app('plain'),
        _app('star', trending: true, apk: true),
        _app('mid', apk: true),
      ],
    );
    final board = catalog.leaderboard(previousRanks: {'star': 3, 'mid': 1});
    expect(board.first.app.slug, 'star');
    expect(board.first.movement, 2);
    expect(board[1].app.slug, 'mid');
    expect(board[1].movement, -1);
    expect(board[2].isNewEntry, isTrue);
    expect(board[2].movement, isNull);
  });

  test('Daily updates sabse naye pehle', () {
    final catalog = Catalog(
      generatedAt: '',
      apps: [
        _app('old', dateAdded: '2026-12-01'),
        _app('new', dateAdded: '2026-12-22'),
        _app('mid', dateAdded: '2026-12-10'),
      ],
    );
    expect(catalog.dailyUpdates.map((a) => a.slug).toList(), [
      'new',
      'mid',
      'old',
    ]);
  });

  test('Download task restore — chal raha paused banta hai', () {
    final task = DownloadTask.fromJson({
      'slug': 'x',
      'name': 'X',
      'url': 'https://example.com/x.apk',
      'status': 'downloading',
      'downloadedBytes': 500,
      'totalBytes': 1000,
    });
    expect(task.status, DownloadStatus.paused);
    expect(task.fraction, 0.5);
  });

  test('Self-update version compare', () {
    expect(UpdateService.isNewer('4.3.0', '4.2.0'), isTrue);
    expect(UpdateService.isNewer('4.2.0', '4.2.0'), isFalse);
    expect(UpdateService.isNewer('4.1.9', '4.2.0'), isFalse);
    expect(UpdateService.isNewer('5.0.0', '4.2.0'), isTrue);
    // Installed version kabhi update nahi banta.
    expect(
      UpdateService.isNewer(KadakVersion.current, KadakVersion.current),
      isFalse,
    );
  });

  test('Duplicate download task restore par ek ho jata hai', () {
    final manager = DownloadManager();
    manager.restore([
      {
        'slug': 'kadak-store-self',
        'name': 'Kadak Store',
        'url': 'https://example.com/a.apk',
        'version': '4.3.0',
        'status': 'failed',
        'downloadedBytes': 100,
        'totalBytes': 100,
      },
      {
        'slug': 'kadak-store-self',
        'name': 'Kadak Store',
        'url': 'https://example.com/a.apk',
        'version': '4.3.0',
        'status': 'completed',
        'downloadedBytes': 100,
        'totalBytes': 100,
      },
    ]);
    expect(manager.tasks.length, 1);
    // Completed task ki APK file na ho toh Install dead lagta tha —
    // ab woh failed banti hai taaki Retry/Redownload dikhe.
    expect(manager.tasks.single.status, DownloadStatus.failed);
  });

  test('Cleaner clearCompleted — sirf completed hate, file bhi', () async {
    final dir = await Directory.systemTemp.createTemp('kadak_cleaner');
    final apk = File('${dir.path}/done.apk');
    await apk.writeAsBytes([1, 2, 3]);
    final manager = DownloadManager();
    manager.tasks.addAll([
      DownloadTask(
        slug: 'done',
        name: 'Done',
        url: 'https://example.com/done.apk',
        status: DownloadStatus.completed,
        downloadedBytes: 3,
        totalBytes: 3,
        filePath: apk.path,
      ),
      DownloadTask(
        slug: 'paused',
        name: 'Paused',
        url: 'https://example.com/paused.apk',
        status: DownloadStatus.paused,
      ),
    ]);
    final count = await manager.clearCompleted();
    expect(count, 1);
    expect(manager.tasks.single.slug, 'paused');
    expect(await apk.exists(), isFalse);
    await dir.delete(recursive: true);
  });

  test('Catalog asal metadata parse, fake rating nahi banta', () {
    final app = CatalogApp.fromJson({
      'slug': 'x',
      'name': 'X',
      'category': 'Video',
      'developer': 'Dev',
      'screenshots': ['https://e.com/a.png', 'http://bad'],
      'rating': 4.5,
      'reviewCount': 12,
      'license': 'GPL-3.0',
    });
    expect(app.developerLabel, 'Dev');
    expect(app.screenshots, ['https://e.com/a.png']);
    expect(app.rating, 4.5);
    final bare = CatalogApp.fromJson({'slug': 'y', 'name': 'Y'});
    expect(bare.rating, isNull);
    expect(bare.screenshots, isEmpty);
  });
}
