import 'package:flutter_test/flutter_test.dart';
import 'package:kadak_store/design_system/themes/kadak_themes.dart';
import 'package:kadak_store/shared/models/catalog_app.dart';

void main() {
  test('9 themes hain aur Neon Dark default hai', () {
    expect(KadakThemes.all.length, 9);
    expect(KadakThemes.byId('neon-dark').name, 'Neon Dark');
    expect(KadakThemes.byId('galat-id').id, 'neon-dark');
  });

  test('Catalog parse — fake field nahi banta', () {
    final catalog = Catalog.fromJson({
      'generatedAt': '2026-12-22',
      'apps': [
        {
          'slug': 'demo',
          'name': 'Demo App',
          'category': 'Utilities',
          'tag': 'Test',
          'description': 'Desc',
          'limit': '',
          'guide': ['Step 1'],
          'iconUrl': null,
          'emoji': '📱',
          'dateAdded': '2026-12-22',
          'trending': false,
          'link': 'https://example.com',
          'repo': null,
          'apkUrl': null,
          'apkSizeBytes': null,
          'latestVersion': null,
        },
      ],
    });
    expect(catalog.apps.length, 1);
    expect(catalog.apps.first.hasDirectApk, isFalse);
    expect(catalog.todaysPick?.slug, 'demo');
  });
}
