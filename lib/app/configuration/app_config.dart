/// Environment configuration. Secrets yahan kabhi nahi — server par rehte hain.
enum AppEnvironment { development, testing, production }

class AppConfig {
  const AppConfig({required this.environment, required this.catalogUrl});

  final AppEnvironment environment;

  /// Asal catalog — Tech Kadak ka verified open-source app catalog.
  final String catalogUrl;

  static const production = AppConfig(
    environment: AppEnvironment.production,
    catalogUrl:
        'https://raw.githubusercontent.com/techkadak/kadakstore-oss/main/catalog/app-catalog.json',
  );

  static const websiteUrl = 'https://techkadak.github.io/';
  static const instagramUrl = 'https://www.instagram.com/techkadak/';
  static const youtubeUrl = 'https://www.youtube.com/@techkadak';
  static const telegramUrl = 'https://t.me/techkadak';
  static const githubUrl = 'https://github.com/techkadak/kadak-store';
}
