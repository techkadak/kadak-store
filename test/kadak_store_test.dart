import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kadak_store/app/configuration/app_config.dart';
import 'package:kadak_store/core/animations/animations.dart';
import 'package:kadak_store/design_system/themes/kadak_themes.dart';
import 'package:kadak_store/features/downloads/download_manager.dart';
import 'package:kadak_store/features/downloads/update_service.dart';
import 'package:kadak_store/shared/models/catalog_app.dart';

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

  test('9 themes, Kadak Pink default pink/magenta hai', () {
    expect(KadakThemes.all.length, 9);
    final def = KadakThemes.byId('neon-dark');
    expect(def.name, 'Kadak Pink');
    expect(def.background, const Color(0xFF050409));
    expect(def.accent, const Color(0xFFF044B5));
    expect(def.accentSecondary, const Color(0xFFA83BDA));
    expect(KadakThemes.byId('galat-id').id, 'neon-dark');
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
    expect(manager.tasks.single.status, DownloadStatus.completed);
  });
}
