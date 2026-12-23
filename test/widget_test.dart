import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kadak_store/app/configuration/app_config.dart';
import 'package:kadak_store/design_system/themes/kadak_themes.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kadak_store/design_system/themes/theme_builder.dart';
import 'package:kadak_store/design_system/tokens/kadak_tokens.dart';
import 'package:kadak_store/features/downloads/download_experience.dart';
import 'package:kadak_store/features/downloads/download_manager.dart';
import 'package:kadak_store/features/downloads/update_popup.dart';
import 'package:kadak_store/features/downloads/update_service.dart';
import 'package:kadak_store/features/home/home_screen.dart';
import 'package:kadak_store/features/settings/settings_screen.dart';
import 'package:kadak_store/shared/models/catalog_app.dart';
import 'package:kadak_store/shared/providers/app_providers.dart';
import 'package:kadak_store/features/launch/cinematic_launch.dart';
import 'package:kadak_store/features/social/follow_like_popup.dart';
import 'package:kadak_store/shared/widgets/cards/card_animation.dart';
import 'package:kadak_store/shared/widgets/effects/kadak_effects.dart';
import 'package:kadak_store/shared/widgets/navigation/kadak_bottom_nav.dart';
import 'package:kadak_store/shared/widgets/progress/download_animation.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Bottom nav labels ek line, kat-te nahi', (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          bottomNavigationBar: KadakBottomNav(
            tokens: KadakThemes.neonDark,
            selectedIndex: 0,
            onSelected: (_) {},
          ),
        ),
      ),
    );
    for (final label in ['Today', 'Apps', 'Games', 'Search', 'My Apps']) {
      expect(find.text(label), findsOneWidget);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('Har nav choice aur download style bina overflow banta hai', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    for (final choice in KadakNavChoice.values) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            bottomNavigationBar: KadakBottomNav(
              tokens: KadakThemes.retroArcade,
              choice: choice,
              selectedIndex: 2,
              onSelected: (_) {},
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull, reason: choice.name);
    }
    for (final style in KadakDownloadStyle.values) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: KadakDownloadAnimation(
                tokens: KadakThemes.cinematicStream,
                style: style,
                fraction: 0.65,
              ),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull, reason: style.name);
    }
  });

  testWidgets('Theme gallery aur preview bina overflow khulta hai', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: buildKadakTheme(KadakThemes.neonDark, 'Sora'),
          home: const ThemesScreen(),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Complete UI Themes'), findsOneWidget);
    expect(find.text('Kadak Light'), findsWidgets);
    await tester.tap(find.byType(PageView).first);
    await tester.pumpAndSettle();
    expect(find.text('Apply Theme'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Social sequence Instagram YouTube Telegram 3D flip se, '
      'Maybe Later/X se next, session mein dobara nahi', (tester) async {
    FollowLikePopupController.resetForTest();
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    late BuildContext ctx;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            ctx = context;
            return const Scaffold(body: Text('Home'));
          },
        ),
      ),
    );
    final shown = FollowLikePopupController.showIfNeeded(
      ctx,
      tokens: KadakThemes.neonLime,
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 750));
    // Pehla card Instagram.
    expect(find.bySemanticsLabel('Follow on Instagram'), findsOneWidget);
    expect(find.bySemanticsLabel('Maybe Later'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Maybe Later'));
    await tester.pumpAndSettle();
    // Dusra card YouTube, X se skip.
    expect(find.bySemanticsLabel('Subscribe on YouTube'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Band karo'));
    await tester.pumpAndSettle();
    // Teesra card Telegram, Maybe Later se sequence khatam.
    expect(find.bySemanticsLabel('Join on Telegram'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Maybe Later'));
    await tester.pumpAndSettle();
    expect(await shown, isTrue);
    expect(find.bySemanticsLabel('Join on Telegram'), findsNothing);
    // Usi session mein dobara nahi khulta.
    expect(
      await FollowLikePopupController.showIfNeeded(
        ctx,
        tokens: KadakThemes.neonLime,
      ),
      isFalse,
    );
    expect(tester.takeException(), isNull);
  });

  test('Cinematic splash exact 3 second, flip 700/450ms, card order sahi', () {
    expect(KadakSplashScreen.duration, const Duration(milliseconds: 3000));
    expect(
      SocialFlipTransition.enterDuration,
      const Duration(milliseconds: 700),
    );
    expect(
      SocialFlipTransition.exitDuration,
      const Duration(milliseconds: 450),
    );
    expect(SocialPopupSequence.cards.map((c) => c.name).toList(), [
      'Instagram',
      'YouTube',
      'Telegram',
    ]);
    for (final card in SocialPopupSequence.cards) {
      expect(card.artworkBytes.length, greaterThan(50000), reason: card.name);
      expect(isSafeSocialUrl(card.url), isTrue, reason: card.name);
    }
  });

  test('Social link sirf https wala safe hai', () {
    expect(isSafeSocialUrl('https://www.instagram.com/techkadak'), isTrue);
    expect(isSafeSocialUrl('http://www.instagram.com/techkadak'), isFalse);
    expect(isSafeSocialUrl('javascript:alert(1)'), isFalse);
    expect(isSafeSocialUrl(''), isFalse);
    expect(isSafeSocialUrl('https://'), isFalse);
  });

  testWidgets('Har card animation style bina overflow chalta hai', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    for (final style in KadakCardAnimationStyle.values) {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: Center(
                child: AnimatedKadakCard(
                  tokens: KadakThemes.neonLime,
                  styleOverride: style,
                  index: 2,
                  child: const SizedBox(
                    width: 220,
                    height: 110,
                    child: Card(child: Center(child: Text('Kadak Card'))),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Kadak Card'), findsOneWidget, reason: style.name);
      expect(tester.takeException(), isNull, reason: style.name);
    }
  });

  testWidgets('Chalti headline marquee aur animated headline styles', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    SharedPreferences.setMockInitialValues({});
    for (final style in KadakHeadlineStyle.values) {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(16),
                child: KadakAnimatedHeadline(
                  title: 'Daily Apps',
                  tokens: KadakThemes.neonLime,
                  style: style,
                  base: const TextStyle(fontSize: 19),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull, reason: style.name);
    }
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: KadakMarquee(
              text: 'LocalSend v1.17 • Kazumi • Aura Fitness',
              style: TextStyle(fontSize: 13),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Effects library variants bina overflow render hote hain', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    SharedPreferences.setMockInitialValues({});
    // Har category ke kuch variants asal render karke dekho.
    for (final category in KadakEffectCategory.values) {
      for (final index in [0, 17, 55, 111]) {
        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              home: Scaffold(
                body: Center(
                  child: KadakEffect(
                    spec: KadakEffectRegistry.variantFor(category, index),
                    tokens: KadakThemes.neonLime,
                    child: const SizedBox(
                      width: 120,
                      height: 60,
                      child: ColoredBox(color: Colors.teal),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 350));
        expect(
          tester.takeException(),
          isNull,
          reason: '${category.name}-$index',
        );
      }
    }
  });

  testWidgets('Update popup detail + Later band hota hai', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    var later = false;
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => FilledButton(
                onPressed: () => showKadakUpdatePopup(
                  context,
                  tokens: KadakThemes.neonDark,
                  info: const SelfUpdateInfo(
                    version: '9.9.9',
                    changelog: 'Naya feature aaya hai',
                    apkUrl: 'https://example.com/app.apk',
                    apkSizeBytes: 62 * 1024 * 1024,
                    releaseUrl: 'https://example.com/release',
                  ),
                  installedVersion: '4.8.0',
                  reduceMotion: true,
                  onLater: () => later = true,
                ),
                child: const Text('Kholo'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Kholo'));
    await tester.pumpAndSettle();
    expect(find.text('Kadak Store v9.9.9'), findsOneWidget);
    expect(find.text('Naya feature aaya hai'), findsOneWidget);
    expect(find.text('Update Now — Yahi Download Karo'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Later'));
    await tester.pumpAndSettle();
    expect(later, isTrue);
    expect(find.text('Kadak Store v9.9.9'), findsNothing);
  });

  testWidgets('Social card chhoti screen par bina clipping fit hota hai', (
    tester,
  ) async {
    for (final size in [const Size(360, 640), const Size(800, 360)]) {
      await tester.binding.setSurfaceSize(size);
      final cream = KadakThemes.all.firstWhere((t) => t.name.contains('Cream'));
      await tester.pumpWidget(
        MaterialApp(
          home: SocialPopupSequence(tokens: cream, reduceMotion: true),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.bySemanticsLabel('Follow on Instagram'), findsOneWidget);
      expect(tester.takeException(), isNull, reason: '$size');
    }
    addTearDown(() => tester.binding.setSurfaceSize(null));
  });

  testWidgets('Download panel asal progress/speed/ETA + Pause/Cancel', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final task = DownloadTask(
      slug: 'smarttube',
      name: 'SmartTube',
      url: 'https://example.com/app.apk',
      version: '32.99s',
      totalBytes: 30 * 1024 * 1024,
      downloadedBytes: 18 * 1024 * 1024,
      status: DownloadStatus.downloading,
    )..speedBytesPerSecond = 3 * 1024 * 1024;
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(16),
              child: DownloadExperiencePanel(
                task: task,
                tokens: KadakThemes.neonLime,
                reduceMotion: true,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Downloading'), findsOneWidget);
    expect(find.text('60%'), findsOneWidget);
    expect(find.text('Pause'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);
    expect(find.textContaining('Estimated time'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Download Complete popup Install/Open/Share dikhata hai', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final task = DownloadTask(
      slug: 'smarttube',
      name: 'SmartTube',
      url: 'https://example.com/app.apk',
      version: '32.99s',
      totalBytes: 30 * 1024 * 1024,
      downloadedBytes: 30 * 1024 * 1024,
      status: DownloadStatus.completed,
      filePath: '/data/files/downloads/smarttube.apk',
    );
    var installed = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => FilledButton(
              onPressed: () => showDownloadCompletePopup(
                context,
                task: task,
                tokens: KadakThemes.neonLime,
                reduceMotion: true,
                onInstall: () => installed = true,
              ),
              child: const Text('Kholo'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Kholo'));
    await tester.pumpAndSettle();
    expect(find.text('Download Complete!'), findsOneWidget);
    expect(find.text('smarttube.apk'), findsOneWidget);
    expect(find.text('Install Now'), findsOneWidget);
    expect(find.text('Open File'), findsOneWidget);
    expect(find.text('Share'), findsOneWidget);
    await tester.tap(find.text('Install Now'));
    await tester.pumpAndSettle();
    expect(installed, isTrue);
    expect(tester.takeException(), isNull);
  });

  test('Rauba Bhai banners upload order mein 5 hain', () {
    expect(KadakAssets.raubaBhaiBanners, [
      'assets/banners/rauba-bhai-1.jpg',
      'assets/banners/rauba-bhai-2.jpg',
      'assets/banners/rauba-bhai-3.jpg',
      'assets/banners/rauba-bhai-4.jpg',
      'assets/banners/rauba-bhai-5.jpg',
    ]);
  });

  testWidgets('Home reference sections bina overflow, Wallpapers nahi', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    CatalogApp app(String slug, String name) => CatalogApp(
      slug: slug,
      name: name,
      category: 'Tools',
      tag: 'Kaam ka app',
      description: 'Asal description jo card par dikhegi.',
      limit: '',
      guide: const [],
      iconUrl: null,
      emoji: '📱',
      dateAdded: '2026-12-23',
      trending: true,
      link: 'https://example.com/$slug',
      repo: 'owner/$slug',
      apkUrl: 'https://example.com/$slug.apk',
      apkSizeBytes: 1024,
      latestVersion: '1.0.0',
    );
    final catalog = Catalog(
      generatedAt: '2026-12-23',
      apps: [app('alpha', 'Alpha'), app('beta', 'Beta')],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          catalogProvider.overrideWith((ref) async => catalog),
          downloadManagerProvider.overrideWith((ref) => DownloadManager()),
        ],
        child: const MaterialApp(home: HomeScreen()),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Hi Rohit 👋'), findsOneWidget);
    expect(find.text("Today's Picks"), findsOneWidget);
    expect(find.text("🔥 TODAY'S APP"), findsOneWidget);
    expect(find.text('Get App'), findsOneWidget);
    for (var i = 0; i < 6; i++) {
      await tester.drag(find.byType(ListView).first, const Offset(0, -500));
      await tester.pump(const Duration(milliseconds: 120));
      if (find.text('Download').evaluate().isNotEmpty) break;
    }
    expect(find.text('Download'), findsWidgets);
    expect(find.text('Wallpapers'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Home exact order, 360-430 widths overflow nahi', (tester) async {
    SharedPreferences.setMockInitialValues({});
    CatalogApp app(String slug, String name) => CatalogApp(
      slug: slug,
      name: name,
      category: 'Tools',
      tag: 'Kaam ka app',
      description: 'Asal description jo card par dikhegi.',
      limit: '',
      guide: const [],
      iconUrl: null,
      emoji: '📱',
      dateAdded: '2026-12-23',
      trending: true,
      link: 'https://example.com/$slug',
      repo: 'owner/$slug',
      apkUrl: 'https://example.com/$slug.apk',
      apkSizeBytes: 1024,
      latestVersion: '1.0.0',
    );
    final catalog = Catalog(
      generatedAt: '2026-12-23',
      apps: [app('alpha', 'Alpha'), app('beta', 'Beta'), app('gamma', 'Gamma')],
    );
    for (final width in [360.0, 375.0, 390.0, 414.0, 430.0]) {
      await tester.binding.setSurfaceSize(Size(width, 844));
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            catalogProvider.overrideWith((ref) async => catalog),
            downloadManagerProvider.overrideWith((ref) => DownloadManager()),
          ],
          child: MaterialApp(key: ValueKey(width), home: const HomeScreen()),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Hi Rohit 👋'), findsOneWidget, reason: 'width $width');
      expect(find.text('Discover Something New'), findsOneWidget);
      final seen = <String>[];
      const headings = [
        "Today's Featured App",
        'Categories',
        'Popular apps everyone is exploring.',
        'Fresh releases and important updates for you.',
        'Recently Added',
      ];
      for (var i = 0; i < 60; i++) {
        for (final h in headings) {
          if (!seen.contains(h) && find.text(h).evaluate().isNotEmpty) {
            seen.add(h);
          }
        }
        if (seen.length == headings.length) break;
        await tester.drag(find.byType(ListView).first, const Offset(0, -320));
        await tester.pump(const Duration(milliseconds: 60));
      }
      expect(seen, headings, reason: 'order width $width');
      expect(find.text('Wallpapers'), findsNothing);
      expect(find.text('Kadak Store ke official banners'), findsNothing);
      expect(tester.takeException(), isNull, reason: 'overflow width $width');
    }
    addTearDown(() => tester.binding.setSurfaceSize(null));
  });
}
