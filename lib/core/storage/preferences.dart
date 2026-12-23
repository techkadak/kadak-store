import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// User preferences — theme, font, bookmarks, onboarding, auth session,
/// settings, download history, ranking snapshot.
/// Sab restart par wapas milta hai. Password kabhi yahan store nahi hota.
class Preferences {
  Preferences(this._prefs);
  final SharedPreferences _prefs;

  static Future<Preferences> load() async =>
      Preferences(await SharedPreferences.getInstance());

  String get themeId => _prefs.getString('themeId') ?? 'neon-lime';
  Future<void> setThemeId(String id) => _prefs.setString('themeId', id);

  String? get downloadStyle => _prefs.getString('downloadStyle');
  Future<void> setDownloadStyle(String v) =>
      _prefs.setString('downloadStyle', v);

  String? get navChoice => _prefs.getString('navChoice');
  Future<void> setNavChoice(String v) => _prefs.setString('navChoice', v);

  String? get cardAnimationStyle => _prefs.getString('cardAnimationStyle');
  Future<void> setCardAnimationStyle(String v) =>
      _prefs.setString('cardAnimationStyle', v);

  String? get headlineStyle => _prefs.getString('headlineStyle');
  Future<void> setHeadlineStyle(String v) =>
      _prefs.setString('headlineStyle', v);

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

  bool get onboardingDone => _prefs.getBool('onboardingDone') ?? false;
  Future<void> setOnboardingDone(bool v) => _prefs.setBool('onboardingDone', v);

  bool get socialSeen => _prefs.getBool('socialSeen') ?? false;
  Future<void> setSocialSeen(bool v) => _prefs.setBool('socialSeen', v);

  String get authMode => _prefs.getString('authMode') ?? 'none';
  Future<void> setAuthMode(String mode) => _prefs.setString('authMode', mode);

  String? get guestId => _prefs.getString('guestId');
  Future<void> setGuestId(String id) => _prefs.setString('guestId', id);

  String get displayName => _prefs.getString('displayName') ?? 'Guest';
  Future<void> setDisplayName(String name) =>
      _prefs.setString('displayName', name);

  Future<void> clearAuth() async {
    await _prefs.remove('authMode');
    await _prefs.remove('guestId');
    await _prefs.remove('displayName');
  }

  bool get reduceMotion => _prefs.getBool('reduceMotion') ?? false;
  Future<void> setReduceMotion(bool v) => _prefs.setBool('reduceMotion', v);

  double get animationIntensity =>
      _prefs.getDouble('animationIntensity') ?? 1.0;
  Future<void> setAnimationIntensity(double v) =>
      _prefs.setDouble('animationIntensity', v.clamp(0.0, 1.0));

  bool get wifiOnlyDownloads => _prefs.getBool('wifiOnlyDownloads') ?? false;
  Future<void> setWifiOnlyDownloads(bool v) =>
      _prefs.setBool('wifiOnlyDownloads', v);

  bool get downloadNotifications =>
      _prefs.getBool('downloadNotifications') ?? true;
  Future<void> setDownloadNotifications(bool v) =>
      _prefs.setBool('downloadNotifications', v);

  bool get updateNotifications => _prefs.getBool('updateNotifications') ?? true;
  Future<void> setUpdateNotifications(bool v) =>
      _prefs.setBool('updateNotifications', v);

  String? get dismissedUpdateVersion =>
      _prefs.getString('dismissedUpdateVersion');
  Future<void> setDismissedUpdateVersion(String v) =>
      _prefs.setString('dismissedUpdateVersion', v);

  List<Map<String, dynamic>> get downloadHistory {
    final raw = _prefs.getString('downloadHistory');
    if (raw == null || raw.isEmpty) return const [];
    try {
      return (jsonDecode(raw) as List)
          .whereType<Map<String, dynamic>>()
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<void> setDownloadHistory(List<Map<String, dynamic>> items) =>
      _prefs.setString('downloadHistory', jsonEncode(items));

  Map<String, String> get packageMap {
    final raw = _prefs.getString('packageMap');
    if (raw == null || raw.isEmpty) return const {};
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      return map.map((k, v) => MapEntry(k, v.toString()));
    } catch (_) {
      return const {};
    }
  }

  Future<void> setPackageFor(String slug, String packageName) async {
    final next = {...packageMap, slug: packageName};
    await _prefs.setString('packageMap', jsonEncode(next));
  }

  /// Ranking snapshot — pichhle din ke rank se movement nikalta hai.
  Map<String, int> get rankingSnapshot {
    final raw = _prefs.getString('rankingSnapshot');
    if (raw == null || raw.isEmpty) return const {};
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      return map.map((k, v) => MapEntry(k, (v as num).toInt()));
    } catch (_) {
      return const {};
    }
  }

  String? get rankingSnapshotDate => _prefs.getString('rankingSnapshotDate');

  Future<void> setRankingSnapshot(Map<String, int> ranks, String date) async {
    await _prefs.setString('rankingSnapshot', jsonEncode(ranks));
    await _prefs.setString('rankingSnapshotDate', date);
  }

  /// Settings reset — bookmarks/onboarding/auth bache rehte hain.
  Future<void> resetSettings() async {
    for (final key in [
      'themeId',
      'fontFamily',
      'reduceMotion',
      'animationIntensity',
      'wifiOnlyDownloads',
      'downloadNotifications',
      'updateNotifications',
      'downloadStyle',
      'navChoice',
      'headlineStyle',
      'cardAnimationStyle',
    ]) {
      await _prefs.remove(key);
    }
  }
}
