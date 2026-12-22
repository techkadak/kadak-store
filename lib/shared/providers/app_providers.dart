import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/catalog_api.dart';
import '../../core/storage/preferences.dart';
import '../../design_system/themes/kadak_themes.dart';
import '../../design_system/tokens/kadak_tokens.dart';
import '../models/catalog_app.dart';

final preferencesProvider =
    FutureProvider<Preferences>((ref) => Preferences.load());

final catalogApiProvider = Provider<CatalogApi>((ref) => CatalogApi());

final catalogProvider = FutureProvider<Catalog>(
  (ref) => ref.watch(catalogApiProvider).fetchCatalog(),
);

class ThemeNotifier extends StateNotifier<KadakTokens> {
  ThemeNotifier(this._ref) : super(KadakThemes.neonDark) {
    _restore();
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

final themeProvider =
    StateNotifierProvider<ThemeNotifier, KadakTokens>((ref) => ThemeNotifier(ref));

class FontNotifier extends StateNotifier<String> {
  FontNotifier(this._ref) : super('Sora') {
    _restore();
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

final fontProvider =
    StateNotifierProvider<FontNotifier, String>((ref) => FontNotifier(ref));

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

final bookmarksProvider =
    StateNotifierProvider<BookmarksNotifier, Set<String>>(
        (ref) => BookmarksNotifier(ref));
