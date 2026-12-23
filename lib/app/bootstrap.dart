import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/logging/app_logger.dart';
import '../core/storage/preferences.dart';
import '../design_system/themes/kadak_themes.dart';
import '../shared/providers/app_providers.dart';
import 'app.dart';

Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();
  FlutterError.onError = (details) {
    AppLogger.error('Flutter error', details.exception, details.stack);
  };
  // Theme/font pehle frame se pehle load — restart par flicker nahi.
  final prefs = await Preferences.load();
  runApp(
    ProviderScope(
      overrides: [
        preferencesProvider.overrideWith((ref) async => prefs),
        themeProvider.overrideWith(
          (ref) => ThemeNotifier(ref, initial: KadakThemes.byId(prefs.themeId)),
        ),
        fontProvider.overrideWith(
          (ref) => FontNotifier(ref, initial: prefs.fontFamily),
        ),
      ],
      child: const KadakStoreApp(),
    ),
  );
}
