/// Catalog ka ek asal app. Koi fake rating/download count nahi hai —
/// jo field catalog mein nahi, woh null rehta hai aur UI mein dikhta nahi.
class CatalogApp {
  const CatalogApp({
    required this.slug,
    required this.name,
    required this.category,
    required this.tag,
    required this.description,
    required this.limit,
    required this.guide,
    required this.iconUrl,
    required this.emoji,
    required this.dateAdded,
    required this.trending,
    required this.link,
    required this.repo,
    required this.apkUrl,
    required this.apkSizeBytes,
    required this.latestVersion,
    this.platforms = const {'android'},
    this.developer,
    this.screenshots = const [],
    this.rating,
    this.reviewCount,
    this.downloadCount,
    this.ageRating,
    this.updatedAt,
    this.minAndroidVersion,
    this.license,
    this.privacyUrl,
    this.websiteUrl,
    this.features = const [],
    this.whatsNew,
    this.apkSha256,
    this.packageName,
  });

  final String slug;
  final String name;
  final String category;
  final String tag;
  final String description;
  final String limit;
  final List<String> guide;
  final String? iconUrl;
  final String emoji;
  final String dateAdded;
  final bool trending;
  final String link;
  final String? repo;
  final String? apkUrl;
  final int? apkSizeBytes;
  final String? latestVersion;

  /// Asal platform — catalog field se, warna APK/category se andaza.
  /// 'android' / 'pc' — fake PC listing kabhi nahi banti.
  final Set<String> platforms;

  /// Optional asal metadata — catalog mein ho tabhi UI mein dikhta hai.
  final String? developer;
  final List<String> screenshots;
  final double? rating;
  final int? reviewCount;
  final int? downloadCount;
  final String? ageRating;
  final String? updatedAt;
  final String? minAndroidVersion;
  final String? license;
  final String? privacyUrl;
  final String? websiteUrl;
  final List<String> features;
  final String? whatsNew;
  final String? apkSha256;
  final String? packageName;

  String get developerLabel =>
      developer ??
      (repo != null && repo!.contains('/')
          ? repo!.split('/').first
          : 'Official developer');
  bool get isAndroid => platforms.contains('android');
  bool get isPc => platforms.contains('pc');
  bool get pcOnly => isPc && !isAndroid;
  bool get isGame {
    final hay = '$category $tag $name'.toLowerCase();
    return hay.contains('game') ||
        hay.contains('gaming') ||
        hay.contains('emulator');
  }

  String get platformLabel => isAndroid && isPc
      ? 'Android + PC'
      : isPc
      ? 'PC'
      : 'Android';

  bool get hasDirectApk => apkUrl != null && apkUrl!.isNotEmpty;
  String get downloadUrl => hasDirectApk ? apkUrl! : link;

  factory CatalogApp.fromJson(Map<String, dynamic> json) {
    String s(String key) => (json[key] as String?)?.trim() ?? '';
    String? sn(String key) {
      final v = (json[key] as String?)?.trim();
      return (v == null || v.isEmpty) ? null : v;
    }

    final apk = sn('apkUrl');
    List<String> strList(List<String> keys) {
      for (final k in keys) {
        final v = json[k];
        if (v is List) {
          final out = v
              .map((e) => e.toString().trim())
              .where((e) => e.isNotEmpty)
              .toList();
          if (out.isNotEmpty) return out;
        }
        if (v is String && v.trim().isNotEmpty) return [v.trim()];
      }
      return const [];
    }

    double? dbl(List<String> keys) {
      for (final k in keys) {
        final v = json[k];
        if (v is num) return v.toDouble();
        if (v is String) {
          final d = double.tryParse(v);
          if (d != null) return d;
        }
      }
      return null;
    }

    int? intv(List<String> keys) => dbl(keys)?.round();
    String? firstSn(List<String> keys) {
      for (final k in keys) {
        final v = sn(k);
        if (v != null) return v;
      }
      return null;
    }

    final hay = '${s('category')} ${s('tag')} ${s('name')} ${s('description')}'
        .toLowerCase();
    final rawPlatforms = <String>{};
    for (final key in ['platform', 'platforms', 'os']) {
      final v = json[key];
      if (v is String) rawPlatforms.add(v.toLowerCase());
      if (v is List) {
        rawPlatforms.addAll(v.map((e) => e.toString().toLowerCase()));
      }
    }
    final platforms = <String>{};
    if (rawPlatforms.any((e) => e.contains('android'))) {
      platforms.add('android');
    }
    if (rawPlatforms.any(
      (e) =>
          e.contains('pc') ||
          e.contains('windows') ||
          e.contains('linux') ||
          e.contains('mac') ||
          e.contains('desktop'),
    )) {
      platforms.add('pc');
    }
    if (platforms.isEmpty) {
      if (apk != null) platforms.add('android');
      if (hay.contains('windows') ||
          hay.contains('linux') ||
          hay.contains('macos') ||
          hay.contains('desktop') ||
          hay.contains(' pc ') ||
          s('category').toLowerCase() == 'pc') {
        platforms.add('pc');
      }
      if (platforms.isEmpty) platforms.add('android');
    }
    return CatalogApp(
      platforms: platforms,
      slug: s('slug'),
      name: s('name'),
      category: s('category').isEmpty ? 'Apps' : s('category'),
      tag: s('tag'),
      description: s('description'),
      limit: s('limit'),
      guide: ((json['guide'] as List?) ?? const [])
          .map((e) => e.toString())
          .toList(),
      iconUrl: sn('iconUrl'),
      emoji: s('emoji').isEmpty ? '📱' : s('emoji'),
      dateAdded: s('dateAdded'),
      trending: json['trending'] == true,
      link: s('link'),
      repo: sn('repo'),
      apkUrl: apk,
      apkSizeBytes: (json['apkSizeBytes'] as num?)?.toInt(),
      apkSha256: () {
        final v = sn('sha256')?.toLowerCase();
        return (v != null && RegExp(r'^[0-9a-f]{64}$').hasMatch(v)) ? v : null;
      }(),
      latestVersion: sn('latestVersion'),
      developer: firstSn(['developer', 'developerName', 'author', 'publisher']),
      screenshots: strList([
        'screenshots',
        'screenshotUrls',
        'images',
        'previewImages',
      ]).where((u) => u.startsWith('https://')).toList(),
      rating: dbl(['rating', 'averageRating', 'stars']),
      reviewCount: intv(['reviewCount', 'reviewsCount', 'ratingCount']),
      downloadCount: intv(['downloadCount', 'downloads', 'installs']),
      ageRating: firstSn(['ageRating', 'contentRating', 'age']),
      updatedAt: firstSn([
        'updatedAt',
        'lastUpdated',
        'releaseDate',
        'updated',
      ]),
      minAndroidVersion: firstSn([
        'minAndroidVersion',
        'minAndroid',
        'requiresAndroid',
      ]),
      license: firstSn(['license', 'licence']),
      privacyUrl: firstSn(['privacyUrl', 'privacyPolicy', 'privacy']),
      websiteUrl: firstSn(['websiteUrl', 'website', 'homepage']),
      features: strList(['features', 'keyFeatures', 'highlights']),
      whatsNew: firstSn(['whatsNew', 'releaseNotes', 'changelog']),
      packageName: firstSn(['packageName', 'package', 'applicationId']),
    );
  }
}

class Catalog {
  const Catalog({required this.generatedAt, required this.apps});

  final String generatedAt;
  final List<CatalogApp> apps;

  List<String> get categories {
    final set = <String>{for (final a in apps) a.category};
    final list = set.toList()..sort();
    return list;
  }

  /// Roz ka ek chuna hua app — date se deterministic, fake popularity nahi.
  CatalogApp? get todaysPick {
    if (apps.isEmpty) return null;
    final now = DateTime.now();
    final seed = now.year * 372 + now.month * 31 + now.day;
    final pool = apps.where((a) => a.hasDirectApk).toList();
    final list = pool.isEmpty ? apps : pool;
    return list[seed % list.length];
  }

  factory Catalog.fromJson(Map<String, dynamic> json) {
    final raw = (json['apps'] as List?) ?? const [];
    return Catalog(
      generatedAt: (json['generatedAt'] as String?) ?? '',
      apps: raw
          .whereType<Map<String, dynamic>>()
          .map(CatalogApp.fromJson)
          .where((a) => a.name.isNotEmpty && a.slug.isNotEmpty)
          .toList(),
    );
  }
}

/// Ranking ka ek asal entry — score catalog ke asal signals se banta hai.
/// Fake download/rating kabhi nahi; methodology user ko dikhayi jati hai.
class RankedApp {
  const RankedApp({
    required this.app,
    required this.rank,
    required this.score,
    required this.movement,
    required this.isNewEntry,
  });

  final CatalogApp app;
  final int rank;
  final double score;

  /// Pichhle snapshot se rank badlaav: + matlab upar gaya, null = data nahi.
  final int? movement;
  final bool isNewEntry;
}

extension CatalogDiscovery on Catalog {
  DateTime? _addedDate(CatalogApp app) => DateTime.tryParse(app.dateAdded);

  /// Sabse nayi dateAdded wale apps pehle — Daily Updates section.
  List<CatalogApp> get dailyUpdates {
    final sorted = [...apps]
      ..sort((a, b) {
        final da = _addedDate(a);
        final db = _addedDate(b);
        if (da == null && db == null) return a.name.compareTo(b.name);
        if (da == null) return 1;
        if (db == null) return -1;
        return db.compareTo(da);
      });
    return sorted;
  }

  /// Aaj (ya catalog ki sabse nayi date par) jude apps — NEW TODAY badge.
  List<CatalogApp> get newToday {
    final dates = apps.map(_addedDate).whereType<DateTime>().toList();
    if (dates.isEmpty) return const [];
    dates.sort();
    final latest = dates.last;
    final now = DateTime.now();
    final isToday =
        latest.year == now.year &&
        latest.month == now.month &&
        latest.day == now.day;
    if (!isToday) return const [];
    return apps.where((a) {
      final d = _addedDate(a);
      return d != null &&
          d.year == latest.year &&
          d.month == latest.month &&
          d.day == latest.day;
    }).toList();
  }

  bool isNewToday(CatalogApp app) => newToday.any((a) => a.slug == app.slug);

  /// Transparent ranking score (0-100), sirf asal catalog signals:
  /// trending flag 35, direct APK 25, recency 25 (30 din mein ghata),
  /// guide+limit completeness 15. GitHub stars/download invent nahi.
  double rankingScore(CatalogApp app) {
    var score = 0.0;
    if (app.trending) score += 35;
    if (app.hasDirectApk) score += 25;
    final added = _addedDate(app);
    if (added != null) {
      final days = DateTime.now().difference(added).inDays;
      if (days <= 0) {
        score += 25;
      } else if (days < 30) {
        score += 25 * (1 - days / 30);
      }
    }
    if (app.guide.isNotEmpty) score += 8;
    if (app.limit.isNotEmpty) score += 4;
    if (app.latestVersion != null) score += 3;
    return score;
  }

  /// Leaderboard — previousRanks snapshot ho toh movement asal, warna null.
  List<RankedApp> leaderboard({
    String? category,
    Map<String, int> previousRanks = const {},
    int limit = 10,
  }) {
    final pool = category == null
        ? [...apps]
        : apps.where((a) => a.category == category).toList();
    pool.sort((a, b) {
      final byScore = rankingScore(b).compareTo(rankingScore(a));
      return byScore != 0 ? byScore : a.name.compareTo(b.name);
    });
    return [
      for (var i = 0; i < pool.length && i < limit; i++)
        RankedApp(
          app: pool[i],
          rank: i + 1,
          score: rankingScore(pool[i]),
          movement: previousRanks.containsKey(pool[i].slug)
              ? previousRanks[pool[i].slug]! - (i + 1)
              : null,
          isNewEntry:
              previousRanks.isNotEmpty &&
              !previousRanks.containsKey(pool[i].slug),
        ),
    ];
  }

  List<CatalogApp> get trendingApps => apps.where((a) => a.trending).toList();

  List<CatalogApp> get androidApps => apps.where((a) => a.isAndroid).toList();
  List<CatalogApp> get pcApps => apps.where((a) => a.isPc).toList();
  List<CatalogApp> get gameApps => apps.where((a) => a.isGame).toList();

  /// Editor Picks — asal signals wali ranking ke top apps.
  List<CatalogApp> get editorPicks =>
      leaderboard(limit: 6).map((r) => r.app).toList();

  /// Category ke asal app counts — chart ke liye.
  Map<String, int> get categoryCounts {
    final counts = <String, int>{};
    for (final app in apps) {
      counts[app.category] = (counts[app.category] ?? 0) + 1;
    }
    return counts;
  }
}
