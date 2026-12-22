import 'package:shared_preferences/shared_preferences.dart';

/// User preferences — theme, font, bookmarks. Restart par wapas milte hain.
class Preferences {
  Preferences(this._prefs);
  final SharedPreferences _prefs;

  static Future<Preferences> load() async =>
      Preferences(await SharedPreferences.getInstance());

  String get themeId => _prefs.getString('themeId') ?? 'neon-dark';
  Future<void> setThemeId(String id) => _prefs.setString('themeId', id);

  String get fontFamily => _prefs.getString('fontFamily') ?? 'Sora';
  Future<void> setFontFamily(String font) =>
      _prefs.setString('fontFamily', font);

  Set<String> get bookmarks =>
      (_prefs.getStringList('bookmarks') ?? const []).toSet();
  Future<void> setBookmarks(Set<String> slugs) =>
      _prefs.setStringList('bookmarks', slugs.toList());

  List<String> get recentSearches =>
      _prefs.getStringList('recentSearches') ?? const [];
  Future<void> setRecentSearches(List<String> searches) =>
      _prefs.setStringList('recentSearches', searches.take(10).toList());
}
