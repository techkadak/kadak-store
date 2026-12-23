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
import '../../features/downloads/download_manager.dart';
import '../../features/downloads/update_popup.dart';
import '../../features/settings/settings_screen.dart';
import '../../features/social/follow_like_popup.dart';
import '../../shared/providers/app_providers.dart';
import '../../shared/widgets/navigation/kadak_bottom_nav.dart';

/// Central navigation — splash se shuru, 5 tab shell
/// (Today/Apps/Games/Search/My Apps), state preserve.
/// Settings avatar se, Categories More tile se push hota hai.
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
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) =>
          InstallResumeWatcher(child: _Shell(shell: navigationShell)),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(path: '/apps', builder: (_, _) => const HomeScreen()),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(path: '/explore', builder: (_, _) => const ExploreScreen()),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/games',
              builder: (_, _) => const AppListScreen(kind: 'games'),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/search',
              builder: (_, _) => const ExploreScreen(searchMode: true),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(path: '/my-apps', builder: (_, _) => const MyAppsScreen()),
          ],
        ),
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
    GoRoute(path: '/categories', builder: (_, _) => const CategoriesScreen()),
    GoRoute(path: '/settings', builder: (_, _) => const SettingsScreen()),
    GoRoute(path: '/updates', builder: (_, _) => const UpdateCenterScreen()),
    GoRoute(path: '/themes', builder: (_, _) => const ThemesScreen()),
    GoRoute(path: '/browser', builder: (_, _) => const BrowserScreen()),
    GoRoute(path: '/cleaner', builder: (_, _) => const CleanerScreen()),
  ],
  errorBuilder: (context, state) => Scaffold(
    appBar: AppBar(title: const Text('Kadak Store')),
    body: const Center(child: Text('Ye page nahi mila.')),
  ),
);

/// 5-tab shell — har tab ka state preserve (indexedStack), back dabane
/// par pehle Home, Home par back matlab app band. Fresh launch par
/// Follow & Like popup ek baar, splash/onboarding/auth ke baad hi.
class _Shell extends ConsumerStatefulWidget {
  const _Shell({required this.shell});
  final StatefulNavigationShell shell;

  @override
  ConsumerState<_Shell> createState() => _ShellState();
}

class _ShellState extends ConsumerState<_Shell> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await Future<void>.delayed(const Duration(milliseconds: 500));
      if (!mounted) return;
      final settings = ref.read(settingsProvider);
      final reduceMotion =
          settings.reduceMotion || MediaQuery.disableAnimationsOf(context);
      // App khulte hi update popup sabse pehle — download/install
      // popup ke andar hi, phir Follow & Like popup.
      if (settings.updateNotifications) {
        try {
          final info = await ref.read(selfUpdateProvider.future);
          if (mounted && info != null) {
            final prefs = await ref.read(preferencesProvider.future);
            final manager = ref.read(downloadManagerProvider);
            final existing = manager.taskFor(
              selfUpdateSlug,
              version: info.version,
            );
            final dismissed =
                prefs.dismissedUpdateVersion == info.version &&
                existing == null;
            if (mounted && !dismissed) {
              final installed = await ref.read(installedVersionProvider.future);
              if (mounted) {
                await showKadakUpdatePopup(
                  context,
                  tokens: ref.read(themeProvider),
                  info: info,
                  installedVersion: installed,
                  reduceMotion: reduceMotion,
                  onLater: () => prefs.setDismissedUpdateVersion(info.version),
                );
              }
            }
          }
        } catch (_) {
          // Update check fail ho toh app normal khulta hai.
        }
      }
      if (!mounted) return;
      await FollowLikePopupController.showIfNeeded(
        context,
        tokens: ref.read(themeProvider),
        reduceMotion: reduceMotion,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ref.watch(themeProvider);
    final settings = ref.watch(settingsProvider);
    final downloads = ref.watch(downloadManagerProvider);
    final active = downloads.tasks
        .where(
          (t) =>
              t.status == DownloadStatus.downloading ||
              t.status == DownloadStatus.preparing ||
              t.status == DownloadStatus.queued,
        )
        .length;
    final index = widget.shell.currentIndex;
    return PopScope(
      canPop: index == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && index != 0) widget.shell.goBranch(0);
      },
      child: Scaffold(
        body: widget.shell,
        bottomNavigationBar: KadakBottomNav(
          tokens: tokens,
          choice: settings.navChoice,
          reduceMotion:
              settings.reduceMotion || MediaQuery.disableAnimationsOf(context),
          badges: {if (active > 0) 4: active},
          selectedIndex: index,
          onSelected: (i) =>
              widget.shell.goBranch(i, initialLocation: i == index),
        ),
      ),
    );
  }
}
