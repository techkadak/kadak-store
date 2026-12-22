import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/app_details/app_details_screen.dart';
import '../../features/browser/browser_screen.dart';
import '../../features/categories/categories_screen.dart';
import '../../features/cleaner/cleaner_screen.dart';
import '../../features/home/home_screen.dart';
import '../../features/more/more_screen.dart';

/// Central navigation — 5 tab shell, state preserve, back sahi chalta hai.
/// Labels ek line mein rehte hain, kat-te nahi.
final appRouter = GoRouter(
  initialLocation: '/apps',
  routes: [
    ShellRoute(
      builder: (context, state, child) => _Shell(child: child),
      routes: [
        GoRoute(path: '/apps', builder: (_, __) => const HomeScreen()),
        GoRoute(
          path: '/categories',
          builder: (_, __) => const CategoriesScreen(),
        ),
        GoRoute(path: '/browser', builder: (_, __) => const BrowserScreen()),
        GoRoute(path: '/cleaner', builder: (_, __) => const CleanerScreen()),
        GoRoute(path: '/more', builder: (_, __) => const MoreScreen()),
      ],
    ),
    GoRoute(
      path: '/app/:slug',
      builder: (_, state) =>
          AppDetailsScreen(slug: state.pathParameters['slug'] ?? ''),
    ),
  ],
  errorBuilder: (context, state) => Scaffold(
    appBar: AppBar(title: const Text('Kadak Store')),
    body: const Center(child: Text('Ye page nahi mila.')),
  ),
);

class _Shell extends StatelessWidget {
  const _Shell({required this.child});
  final Widget child;

  static const _paths = [
    '/apps',
    '/categories',
    '/browser',
    '/cleaner',
    '/more',
  ];

  int _index(BuildContext context) {
    final location = GoRouterState.of(context).uri.path;
    final i = _paths.indexWhere((p) => location.startsWith(p));
    return i < 0 ? 0 : i;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index(context),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        onDestinationSelected: (i) => context.go(_paths[i]),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.apps_outlined),
            selectedIcon: Icon(Icons.apps),
            label: 'Apps',
          ),
          NavigationDestination(
            icon: Icon(Icons.category_outlined),
            selectedIcon: Icon(Icons.category),
            label: 'Categories',
          ),
          NavigationDestination(
            icon: Icon(Icons.language_outlined),
            selectedIcon: Icon(Icons.language),
            label: 'Browser',
          ),
          NavigationDestination(
            icon: Icon(Icons.cleaning_services_outlined),
            selectedIcon: Icon(Icons.cleaning_services),
            label: 'Cleaner',
          ),
          NavigationDestination(
            icon: Icon(Icons.more_horiz),
            selectedIcon: Icon(Icons.more_horiz),
            label: 'More',
          ),
        ],
      ),
    );
  }
}
