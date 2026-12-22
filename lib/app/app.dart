import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../design_system/themes/theme_builder.dart';
import '../shared/providers/app_providers.dart';
import 'router/app_router.dart';

class KadakStoreApp extends ConsumerWidget {
  const KadakStoreApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = ref.watch(themeProvider);
    final font = ref.watch(fontProvider);
    return MaterialApp.router(
      title: 'Kadak Store',
      debugShowCheckedModeBanner: false,
      theme: buildKadakTheme(tokens, font),
      routerConfig: appRouter,
    );
  }
}
