import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/app_details/app_details_screen.dart';
import '../../features/auth/auth_screen.dart';
import '../../features/browser/browser_screen.dart';
import '../../features/categories/categories_screen.dart';
import '../../features/cleaner/cleaner_screen.dart';
import '../../features/downloads/install_flow.dart';
import '../../features/downloads/my_apps_screen.dart';
import '../../features/explore/explore_screen.dart';
import '../../features/home/home_screen.dart';
import '../../features/onboarding/onboarding_screens.dart';
import '../../features/settings/settings_screen.dart';
import '../../features/wallpapers/wallpaper_screen.dart';
import '../../shared/providers/app_providers.dart';
import '../../shared/widgets/navigation/kadak_bottom_nav.dart';

/// Central navigation — splash se shuru, 5 tab shell
/// (Home/Explore/Categories/My Apps/Settings), state preserve.
final appRouter = GoRouter(
  initialLocation: '/splash',
  routes: [
    GoRoute(path: '/splash', builder: (_, _) => const SplashScreen()),
    GoRoute(path: '/welcome', builder: (_, _) => const WelcomeScreen()),
    GoRoute(path: '/tour', builder: (_, _) => const TourScreen()),
    GoRoute(
      path: '/social',
      builder: (_, state) => SocialScreen(
        fromSettings: state.uri.queryParameters['from'] == 'settings',
      ),
    ),
    GoRoute(path: '/auth', builder: (_, _) => const AuthScreen()),
    GoRoute(
      path: '/auth/email',
      builder: (_, state) => EmailAuthScreen(
        createMode: state.uri.queryParameters['mode'] == 'create',
      ),
    ),
    ShellRoute(
      builder: (context, state, child) =>
          InstallResumeWatcher(child: _Shell(child: child)),
      routes: [
        GoRoute(path: '/apps', builder: (_, _) => const HomeScreen()),
        GoRoute(path: '/explore', builder: (_, _) => const ExploreScreen()),
        GoRoute(
          path: '/categories',
          builder: (_, _) => const CategoriesScreen(),
        ),
        GoRoute(path: '/my-apps', builder: (_, _) => const MyAppsScreen()),
        GoRoute(path: '/settings', builder: (_, _) => const SettingsScreen()),
      ],
    ),
    GoRoute(
      path: '/app/:slug',
      builder: (_, state) =>
          AppDetailsScreen(slug: state.pathParameters['slug'] ?? ''),
    ),
    GoRoute(
      path: '/list/:kind',
      builder: (_, state) =>
          AppListScreen(kind: state.pathParameters['kind'] ?? 'apps'),
    ),
    GoRoute(path: '/updates', builder: (_, _) => const UpdateCenterScreen()),
    GoRoute(path: '/themes', builder: (_, _) => const ThemesScreen()),
    GoRoute(path: '/wallpapers', builder: (_, _) => const WallpaperScreen()),
    GoRoute(path: '/browser', builder: (_, _) => const BrowserScreen()),
    GoRoute(path: '/cleaner', builder: (_, _) => const CleanerScreen()),
  ],
  errorBuilder: (context, state) => Scaffold(
    appBar: AppBar(title: const Text('Kadak Store')),
    body: const Center(child: Text('Ye page nahi mila.')),
  ),
);

class _Shell extends ConsumerWidget {
  const _Shell({required this.child});
  final Widget child;

  static const _paths = [
    '/apps',
    '/explore',
    '/categories',
    '/my-apps',
    '/settings',
  ];

  int _index(BuildContext context) {
    final location = GoRouterState.of(context).uri.path;
    final i = _paths.indexWhere((p) => location.startsWith(p));
    return i < 0 ? 0 : i;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = ref.watch(themeProvider);
    return Scaffold(
      body: child,
      bottomNavigationBar: KadakBottomNav(
        tokens: tokens,
        choice: ref.watch(settingsProvider).navChoice,
        selectedIndex: _index(context),
        onSelected: (i) => context.go(_paths[i]),
      ),
    );
  }
}
