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

/// Bundled artwork — Rohit ka logo + faceless original robot/abstract art.
/// Rohit ki photo repo/app mein nahi hai.
abstract final class KadakAssets {
  static const logo = 'assets/brand/kadak-store-logo.png';
  static const followInstagram = 'assets/brand/follow-instagram.png';
  static const subscribeYoutube = 'assets/brand/subscribe-youtube.png';
  static const hero = 'assets/artwork/hero.webp';
  static const animeBackground = 'assets/artwork/anime-background.webp';
  static const liquidGlass = 'assets/artwork/liquid-glass.webp';
  static const emptyState = 'assets/artwork/empty-state.webp';
  static const updateRobot = 'assets/artwork/update-robot.webp';
  static const browserCleaner = 'assets/artwork/browser-cleaner.webp';
  static const memberCard = 'assets/artwork/member-card.webp';

  /// Rohit ke 5 Rauba Bhai banners — upload order, artwork unchanged.
  static const raubaBhaiBanners = [
    'assets/banners/rauba-bhai-1.jpg',
    'assets/banners/rauba-bhai-2.jpg',
    'assets/banners/rauba-bhai-3.jpg',
    'assets/banners/rauba-bhai-4.jpg',
    'assets/banners/rauba-bhai-5.jpg',
  ];

  static String character(int n) => 'assets/characters/char-$n.webp';
  static String themeBackground(int n) =>
      'assets/themes/bg-${n.toString().padLeft(2, '0')}.webp';
  static String member(int n) =>
      'assets/member/card-${n.toString().padLeft(2, '0')}.webp';
}
