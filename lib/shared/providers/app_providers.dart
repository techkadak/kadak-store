import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/catalog_api.dart';
import '../../core/storage/preferences.dart';
import '../../design_system/themes/kadak_themes.dart';
import '../../design_system/tokens/kadak_tokens.dart';
import '../../features/downloads/download_manager.dart';
import '../../features/downloads/update_service.dart';
import '../models/catalog_app.dart';

final preferencesProvider = FutureProvider<Preferences>(
  (ref) => Preferences.load(),
);

final catalogApiProvider = Provider<CatalogApi>((ref) => CatalogApi());

final catalogProvider = FutureProvider<Catalog>(
  (ref) => ref.watch(catalogApiProvider).fetchCatalog(),
);

class ThemeNotifier extends StateNotifier<KadakTokens> {
  ThemeNotifier(this._ref, {KadakTokens? initial})
    : super(initial ?? KadakThemes.neonLime) {
    if (initial == null) _restore();
  }
  final Ref _ref;

  Future<void> _restore() async {
    final prefs = await _ref.read(preferencesProvider.future);
    state = KadakThemes.byId(prefs.themeId);
  }

  Future<void> select(KadakTokens tokens) async {
    state = tokens;
    final prefs = await _ref.read(preferencesProvider.future);
    await prefs.setThemeId(tokens.id);
  }
}

final themeProvider = StateNotifierProvider<ThemeNotifier, KadakTokens>(
  (ref) => ThemeNotifier(ref),
);

class FontNotifier extends StateNotifier<String> {
  FontNotifier(this._ref, {String? initial}) : super(initial ?? 'Sora') {
    if (initial == null) _restore();
  }
  final Ref _ref;

  Future<void> _restore() async {
    final prefs = await _ref.read(preferencesProvider.future);
    state = prefs.fontFamily;
  }

  Future<void> select(String font) async {
    state = font;
    final prefs = await _ref.read(preferencesProvider.future);
    await prefs.setFontFamily(font);
  }
}

final fontProvider = StateNotifierProvider<FontNotifier, String>(
  (ref) => FontNotifier(ref),
);

class BookmarksNotifier extends StateNotifier<Set<String>> {
  BookmarksNotifier(this._ref) : super(const {}) {
    _restore();
  }
  final Ref _ref;

  Future<void> _restore() async {
    final prefs = await _ref.read(preferencesProvider.future);
    state = prefs.bookmarks;
  }

  Future<void> toggle(String slug) async {
    final next = {...state};
    if (!next.remove(slug)) next.add(slug);
    state = next;
    final prefs = await _ref.read(preferencesProvider.future);
    await prefs.setBookmarks(next);
  }
}

final bookmarksProvider = StateNotifierProvider<BookmarksNotifier, Set<String>>(
  (ref) => BookmarksNotifier(ref),
);

/// Settings state — sab asal persist, restart par wapas.
class SettingsState {
  const SettingsState({
    this.reduceMotion = false,
    this.animationIntensity = 1.0,
    this.wifiOnlyDownloads = false,
    this.downloadNotifications = true,
    this.updateNotifications = true,
    this.downloadStyle = KadakDownloadStyle.cube3d,
    this.navChoice = KadakNavChoice.themeDefault,
    this.headlineStyle = KadakHeadlineStyle.bold,
    this.cardAnimationStyle = KadakCardAnimationStyle.stackSwipe,
  });

  final bool reduceMotion;
  final double animationIntensity;
  final bool wifiOnlyDownloads;
  final bool downloadNotifications;
  final bool updateNotifications;
  final KadakDownloadStyle downloadStyle;
  final KadakNavChoice navChoice;
  final KadakHeadlineStyle headlineStyle;
  final KadakCardAnimationStyle cardAnimationStyle;

  SettingsState copyWith({
    bool? reduceMotion,
    double? animationIntensity,
    bool? wifiOnlyDownloads,
    bool? downloadNotifications,
    bool? updateNotifications,
    KadakDownloadStyle? downloadStyle,
    KadakNavChoice? navChoice,
    KadakHeadlineStyle? headlineStyle,
    KadakCardAnimationStyle? cardAnimationStyle,
  }) => SettingsState(
    reduceMotion: reduceMotion ?? this.reduceMotion,
    animationIntensity: animationIntensity ?? this.animationIntensity,
    wifiOnlyDownloads: wifiOnlyDownloads ?? this.wifiOnlyDownloads,
    downloadNotifications: downloadNotifications ?? this.downloadNotifications,
    updateNotifications: updateNotifications ?? this.updateNotifications,
    downloadStyle: downloadStyle ?? this.downloadStyle,
    navChoice: navChoice ?? this.navChoice,
    headlineStyle: headlineStyle ?? this.headlineStyle,
    cardAnimationStyle: cardAnimationStyle ?? this.cardAnimationStyle,
  );
}

class SettingsNotifier extends StateNotifier<SettingsState> {
  SettingsNotifier(this._ref) : super(const SettingsState()) {
    _restore();
  }
  final Ref _ref;

  Future<void> _restore() async {
    final prefs = await _ref.read(preferencesProvider.future);
    state = SettingsState(
      reduceMotion: prefs.reduceMotion,
      animationIntensity: prefs.animationIntensity,
      wifiOnlyDownloads: prefs.wifiOnlyDownloads,
      downloadNotifications: prefs.downloadNotifications,
      updateNotifications: prefs.updateNotifications,
      downloadStyle: KadakDownloadStyle.byId(prefs.downloadStyle),
      navChoice: KadakNavChoice.byId(prefs.navChoice),
      headlineStyle: KadakHeadlineStyle.byId(prefs.headlineStyle),
      cardAnimationStyle: KadakCardAnimationStyle.byId(
        prefs.cardAnimationStyle,
      ),
    );
  }

  Future<void> update(SettingsState next) async {
    state = next;
    final prefs = await _ref.read(preferencesProvider.future);
    await prefs.setReduceMotion(next.reduceMotion);
    await prefs.setAnimationIntensity(next.animationIntensity);
    await prefs.setWifiOnlyDownloads(next.wifiOnlyDownloads);
    await prefs.setDownloadNotifications(next.downloadNotifications);
    await prefs.setUpdateNotifications(next.updateNotifications);
    await prefs.setDownloadStyle(next.downloadStyle.name);
    await prefs.setNavChoice(next.navChoice.name);
    await prefs.setHeadlineStyle(next.headlineStyle.name);
    await prefs.setCardAnimationStyle(next.cardAnimationStyle.name);
  }

  Future<void> reset() async {
    final prefs = await _ref.read(preferencesProvider.future);
    await prefs.resetSettings();
    state = const SettingsState();
    _ref.invalidate(themeProvider);
    _ref.invalidate(fontProvider);
  }
}

final settingsProvider = StateNotifierProvider<SettingsNotifier, SettingsState>(
  (ref) => SettingsNotifier(ref),
);

/// Auth session — local guest asal, Firebase config aane par link hoga.
class AuthState {
  const AuthState({
    this.mode = 'none',
    this.guestId,
    this.displayName = 'Guest',
  });
  final String mode;
  final String? guestId;
  final String displayName;
  bool get isGuest => mode == 'guest';
  bool get isSignedIn => mode != 'none';
}

class AuthNotifier extends StateNotifier<AuthState> {
  AuthNotifier(this._ref) : super(const AuthState()) {
    _restore();
  }
  final Ref _ref;

  Future<void> _restore() async {
    final prefs = await _ref.read(preferencesProvider.future);
    state = AuthState(
      mode: prefs.authMode,
      guestId: prefs.guestId,
      displayName: prefs.displayName,
    );
  }

  Future<void> continueAsGuest() async {
    final prefs = await _ref.read(preferencesProvider.future);
    final id =
        prefs.guestId ??
        'guest-${DateTime.now().millisecondsSinceEpoch.toRadixString(36)}';
    await prefs.setGuestId(id);
    await prefs.setAuthMode('guest');
    await prefs.setDisplayName('Guest');
    state = AuthState(mode: 'guest', guestId: id, displayName: 'Guest');
  }

  Future<void> signOut() async {
    final prefs = await _ref.read(preferencesProvider.future);
    await prefs.clearAuth();
    state = const AuthState();
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>(
  (ref) => AuthNotifier(ref),
);

final downloadManagerProvider = ChangeNotifierProvider<DownloadManager>((ref) {
  final manager = DownloadManager(
    onPersist: (history) async {
      final prefs = await ref.read(preferencesProvider.future);
      await prefs.setDownloadHistory(history);
    },
  );
  ref.read(preferencesProvider.future).then((prefs) {
    manager.restore(prefs.downloadHistory);
  });
  return manager;
});

final updateServiceProvider = Provider<UpdateService>((ref) => UpdateService());

final installedVersionProvider = FutureProvider<String>(
  (ref) async => await InstallerChannel.appVersion() ?? KadakVersion.current,
);

final selfUpdateProvider = FutureProvider<SelfUpdateInfo?>((ref) async {
  final installed = await ref.watch(installedVersionProvider.future);
  return ref
      .watch(updateServiceProvider)
      .checkSelfUpdate(installedVersion: installed);
});
