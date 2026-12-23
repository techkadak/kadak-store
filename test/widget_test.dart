import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kadak_store/design_system/themes/kadak_themes.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kadak_store/design_system/themes/theme_builder.dart';
import 'package:kadak_store/design_system/tokens/kadak_tokens.dart';
import 'package:kadak_store/features/settings/settings_screen.dart';
import 'package:kadak_store/features/social/follow_like_popup.dart';
import 'package:kadak_store/shared/widgets/cards/card_animation.dart';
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
    for (final label in [
      'Home',
      'Explore',
      'Categories',
      'My Apps',
      'Settings',
    ]) {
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
    expect(find.text('Neon Lime'), findsWidgets);
    await tester.tap(find.byType(PageView).first);
    await tester.pumpAndSettle();
    expect(find.text('Applied Hai'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Follow popup flip se khulta hai, Maybe Later se band, '
      'session mein dobara nahi', (tester) async {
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
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.text('Maybe Later'), findsOneWidget);
    expect(find.text('Subscribe on YouTube'), findsOneWidget);
    expect(find.text('Follow on Instagram'), findsOneWidget);
    expect(find.text('Join Telegram'), findsOneWidget);
    await tester.tap(find.text('Maybe Later'));
    await tester.pumpAndSettle();
    expect(await shown, isTrue);
    expect(find.text('Maybe Later'), findsNothing);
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
}
