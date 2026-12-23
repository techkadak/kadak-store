import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';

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

/// Minimal stored ZIP (APK jaisa structure) test ke liye.
List<int> _zipBytes(Map<String, List<int>> entries) {
  final out = BytesBuilder();
  final central = BytesBuilder();
  void u16(BytesBuilder b, int v) => b.add([v & 0xff, (v >> 8) & 0xff]);
  void u32(BytesBuilder b, int v) =>
      b.add([v & 0xff, (v >> 8) & 0xff, (v >> 16) & 0xff, (v >> 24) & 0xff]);
  for (final entry in entries.entries) {
    final name = entry.key.codeUnits;
    final data = entry.value;
    final offset = out.length;
    u32(out, 0x04034b50);
    u16(out, 20);
    u16(out, 0);
    u16(out, 0);
    u16(out, 0);
    u16(out, 0);
    u32(out, 0);
    u32(out, data.length);
    u32(out, data.length);
    u16(out, name.length);
    u16(out, 0);
    out.add(name);
    out.add(data);

    u32(central, 0x02014b50);
    u16(central, 20);
    u16(central, 20);
    u16(central, 0);
    u16(central, 0);
    u16(central, 0);
    u16(central, 0);
    u32(central, 0);
    u32(central, data.length);
    u32(central, data.length);
    u16(central, name.length);
    u16(central, 0);
    u16(central, 0);
    u16(central, 0);
    u16(central, 0);
    u32(central, 0);
    u32(central, offset);
    central.add(name);
  }
  final cdOffset = out.length;
  final cd = central.toBytes();
  out.add(cd);
  u32(out, 0x06054b50);
  u16(out, 0);
  u16(out, 0);
  u16(out, entries.length);
  u16(out, entries.length);
  u32(out, cd.length);
  u32(out, cdOffset);
  u16(out, 0);
  return out.toBytes();
}

class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.fullBytes, {this.range416 = false, this.failFirst = 0});
  final List<int> fullBytes;
  final bool range416;
  int failFirst;
  final List<String?> ranges = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final range = options.headers['Range'] as String?;
    ranges.add(range);
    if (failFirst > 0) {
      failFirst--;
      throw DioException(
        requestOptions: options,
        type: DioExceptionType.connectionError,
        error: 'net gira (test)',
      );
    }
    if (range != null && range416) {
      return ResponseBody.fromString('', 416);
    }
    if (range != null) {
      final start = int.parse(
        RegExp(r'bytes=(\d+)-').firstMatch(range)!.group(1)!,
      );
      final tail = fullBytes.sublist(start);
      return ResponseBody.fromBytes(
        tail,
        206,
        headers: {
          Headers.contentLengthHeader: ['${tail.length}'],
          'content-range': [
            'bytes $start-${fullBytes.length - 1}/${fullBytes.length}',
          ],
        },
      );
    }
    return ResponseBody.fromBytes(
      fullBytes,
      200,
      headers: {
        Headers.contentLengthHeader: ['${fullBytes.length}'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Future<void> _waitDone(DownloadTask task) async {
  for (var i = 0; i < 200; i++) {
    if (task.status == DownloadStatus.completed ||
        task.status == DownloadStatus.failed) {
      return;
    }
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
  fail('download khatam nahi hua: ${task.status}');
}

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
      for (var i = 1; i <= 3; i++) KadakAssets.member(i),
    ];
    for (final asset in assets) {
      expect(File(asset).existsSync(), isTrue, reason: asset);
      expect(File(asset).lengthSync(), greaterThan(1000), reason: asset);
    }
  });

  test('36 themes, 3 master signature pehle hain', () {
    expect(KadakThemes.all.length, 36);
    expect(KadakThemes.completeUiThemes.length, 27);
    expect(KadakThemes.completeUiThemes.take(3).map((t) => t.id), [
      'kadak-light',
      'kadak-dark',
      'kadak-liquid-glass',
    ]);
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
      'picaverse',
      'viddown-yellow',
      'neon-buttons',
      'focus-glass',
      'zenith',
      'neo-brutal-collections',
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
  test('Download file naam version+URL se alag — purana tail nahi judega', () {
    final a = DownloadManager.fileNameFor(
      slug: 'kadak-store-self',
      version: '5.2.0',
      url: 'https://example.com/v5.2.0.apk',
    );
    final b = DownloadManager.fileNameFor(
      slug: 'kadak-store-self',
      version: '5.3.0',
      url: 'https://example.com/v5.3.0.apk',
    );
    expect(a, isNot(b));
    expect(b, startsWith('kadak-store-self-5_3_0-'));
  });

  test('APK validation — size, checksum, structure sab check', () async {
    final dir = await Directory.systemTemp.createTemp('kadak_validate');
    addTearDown(() => dir.delete(recursive: true));
    final bytes = _zipBytes({
      'AndroidManifest.xml': [1, 2, 3],
      'classes.dex': [4, 5, 6, 7],
    });
    final file = File('${dir.path}/app.apk');
    await file.writeAsBytes(bytes);
    final digest = sha256.convert(bytes).toString();
    expect(
      await DownloadManager.validateApkFile(
        file,
        expectedBytes: bytes.length,
        expectedSha256: digest,
      ),
      isNull,
    );
    expect(
      await DownloadManager.validateApkFile(
        file,
        expectedBytes: bytes.length + 1,
      ),
      'size_mismatch',
    );
    expect(
      await DownloadManager.validateApkFile(file, expectedSha256: '0' * 64),
      'checksum_mismatch',
    );
    // Mili-juli file: purana prefix + kata hua tail.
    await file.writeAsBytes(bytes.sublist(0, bytes.length - 10));
    expect(await DownloadManager.validateApkFile(file), 'invalid_zip');
    await file.writeAsBytes('<html>error</html>'.codeUnits);
    expect(await DownloadManager.validateApkFile(file), 'not_apk');
  });

  test('Checksum parse — GitHub digest aur .sha256 file', () {
    final hex = 'a' * 64;
    expect(UpdateService.parseSha256Digest('sha256:$hex'), hex);
    expect(UpdateService.parseChecksumText('$hex  kadak.apk'), hex);
    expect(UpdateService.parseSha256Digest('galat'), isNull);
  });

  test('Restore — purani shared-naam file delete, saaf retry', () async {
    final dir = await Directory.systemTemp.createTemp('kadak_legacy');
    addTearDown(() => dir.delete(recursive: true));
    final legacy = File('${dir.path}/kadak-store-self.apk');
    await legacy.writeAsBytes([1, 2, 3]);
    final manager = DownloadManager();
    manager.restore([
      {
        'slug': 'kadak-store-self',
        'name': 'Kadak Store',
        'url': 'https://example.com/v5.3.0.apk',
        'version': '5.3.0',
        'status': 'completed',
        'downloadedBytes': 3,
        'totalBytes': 3,
        'filePath': legacy.path,
      },
    ]);
    expect(await legacy.exists(), isFalse);
    expect(manager.tasks.single.status, DownloadStatus.failed);
    expect(manager.tasks.single.error, contains('saaf'));
  });

  test(
    'Kharab resume checksum fail — galat file delete, fresh complete',
    () async {
      final dir = await Directory.systemTemp.createTemp('kadak_resume');
      addTearDown(() => dir.delete(recursive: true));
      final bytes = _zipBytes({
        'AndroidManifest.xml': List.filled(50, 1),
        'classes.dex': List.filled(80, 2),
      });
      const url = 'https://example.com/kadak-v5.4.0.apk';
      final name = DownloadManager.fileNameFor(
        slug: 'kadak-store-self',
        version: '5.4.0',
        url: url,
      );
      // Partial kharab hai (byte badla hua) par PK head sahi hai.
      final partial = [...bytes.sublist(0, 40)];
      partial[10] = 99;
      await File('${dir.path}/$name').writeAsBytes(partial);
      final adapter = _FakeAdapter(bytes);
      final dio = Dio()..httpClientAdapter = adapter;
      final manager = DownloadManager(
        dio: dio,
        downloadDirectoryProvider: () async => dir,
      );
      final task = manager.startTask(
        slug: 'kadak-store-self',
        name: 'Kadak Store',
        url: url,
        version: '5.4.0',
        totalBytes: bytes.length,
        expectedSha256: sha256.convert(bytes).toString(),
      );
      await _waitDone(task);
      expect(task.status, DownloadStatus.completed);
      expect(adapter.ranges.length, 2);
      expect(adapter.ranges.first, 'bytes=40-');
      expect(adapter.ranges.last, isNull);
      expect(await File(task.filePath!).readAsBytes(), bytes);
    },
  );

  test('Resume par 416 — purani file saaf, fresh complete', () async {
    final dir = await Directory.systemTemp.createTemp('kadak_416');
    addTearDown(() => dir.delete(recursive: true));
    final bytes = _zipBytes({'AndroidManifest.xml': List.filled(30, 3)});
    const url = 'https://example.com/kadak-v5.4.0.apk';
    final name = DownloadManager.fileNameFor(
      slug: 'kadak-store-self',
      version: '5.4.0',
      url: url,
    );
    await File('${dir.path}/$name').writeAsBytes(bytes.sublist(0, 20));
    final adapter = _FakeAdapter(bytes, range416: true);
    final dio = Dio()..httpClientAdapter = adapter;
    final manager = DownloadManager(
      dio: dio,
      downloadDirectoryProvider: () async => dir,
    );
    final task = manager.startTask(
      slug: 'kadak-store-self',
      name: 'Kadak Store',
      url: url,
      version: '5.4.0',
      totalBytes: bytes.length,
      expectedSha256: sha256.convert(bytes).toString(),
    );
    await _waitDone(task);
    expect(task.status, DownloadStatus.completed);
    expect(adapter.ranges, ['bytes=20-', null]);
  });

  test('Net gire toh khud dobara try karke complete', () async {
    final dir = await Directory.systemTemp.createTemp('kadak_retry');
    addTearDown(() => dir.delete(recursive: true));
    final bytes = _zipBytes({'AndroidManifest.xml': List.filled(30, 3)});
    const url = 'https://example.com/librepods.apk';
    final adapter = _FakeAdapter(bytes, failFirst: 2);
    final dio = Dio()..httpClientAdapter = adapter;
    final manager = DownloadManager(
      dio: dio,
      downloadDirectoryProvider: () async => dir,
    );
    final task = manager.startTask(
      slug: 'librepods',
      name: 'LibrePods',
      url: url,
      version: '1.0.4',
      totalBytes: bytes.length,
      expectedSha256: sha256.convert(bytes).toString(),
    );
    for (var i = 0; i < 1000; i++) {
      if (task.status == DownloadStatus.completed ||
          task.status == DownloadStatus.failed) {
        break;
      }
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    expect(task.status, DownloadStatus.completed);
    expect(adapter.ranges.length, 3);
  });
}
