import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../design_system/themes/theme_builder.dart';
import '../design_system/themes/themed_background.dart';
import '../shared/providers/app_providers.dart';
import '../shared/widgets/effects/kadak_effects.dart';
import 'router/app_router.dart';

class KadakStoreApp extends ConsumerWidget {
  const KadakStoreApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = ref.watch(themeProvider);
    final font = ref.watch(fontProvider);
    final reduceMotion = ref.watch(settingsProvider).reduceMotion;
    return MaterialApp.router(
      title: 'Kadak Store',
      debugShowCheckedModeBanner: false,
      theme: buildKadakTheme(tokens, font),
      themeAnimationDuration: reduceMotion
          ? Duration.zero
          : tokens.animationDuration,
      themeAnimationCurve: tokens.animationCurve,
      routerConfig: appRouter,
      builder: (context, child) => Stack(
        fit: StackFit.expand,
        children: [
          AnimatedSwitcher(
            duration: reduceMotion ? Duration.zero : tokens.animationDuration,
            child: ThemedBackground(key: ValueKey(tokens.id), tokens: tokens),
          ),
          Positioned.fill(child: KadakParticleField(tokens: tokens)),
          ?child,
        ],
      ),
    );
  }
}
