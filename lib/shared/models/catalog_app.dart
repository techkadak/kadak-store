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

  bool get hasDirectApk => apkUrl != null && apkUrl!.isNotEmpty;
  String get downloadUrl => hasDirectApk ? apkUrl! : link;

  factory CatalogApp.fromJson(Map<String, dynamic> json) {
    String s(String key) => (json[key] as String?)?.trim() ?? '';
    String? sn(String key) {
      final v = (json[key] as String?)?.trim();
      return (v == null || v.isEmpty) ? null : v;
    }

    return CatalogApp(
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
      apkUrl: sn('apkUrl'),
      apkSizeBytes: (json['apkSizeBytes'] as num?)?.toInt(),
      latestVersion: sn('latestVersion'),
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
