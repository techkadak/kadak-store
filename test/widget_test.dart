import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kadak_store/design_system/themes/kadak_themes.dart';
import 'package:kadak_store/shared/widgets/navigation/kadak_bottom_nav.dart';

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
}
