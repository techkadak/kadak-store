import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utilities/format.dart';
import '../../../design_system/tokens/kadak_tokens.dart';
import '../../models/catalog_app.dart';
import '../app_icon.dart';
import '../badges/kadak_badges.dart';
import '../../providers/app_providers.dart';
import '../buttons/kadak_buttons.dart';
import '../effects/kadak_effects.dart';
import '../motion/kadak_motion.dart';
import '../../../features/downloads/installed_apps.dart';
import 'card_animation.dart';

/// Reference style compact app row — icon, naam, fayda, badges, download.
class CompactAppCard extends ConsumerWidget {
  const CompactAppCard({
    super.key,
    required this.app,
    required this.tokens,
    required this.onTap,
    this.onDownload,
    this.isNew = false,
    this.rank,
    this.animationIndex = -1,
  });

  final CatalogApp app;
  final KadakTokens tokens;
  final VoidCallback onTap;
  final VoidCallback? onDownload;
  final bool isNew;
  final int? rank;
  final int animationIndex;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final installed = ref.watch(installedAppsProvider)[app.slug];
    if (installed == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ref.read(installedAppsProvider.notifier).check(app);
      });
    }
    return KadakMotionEntrance(
      index: animationIndex < 0 ? app.slug.hashCode.abs() % 6 : animationIndex,
      child: AnimatedKadakCard(
        tokens: tokens,
        index: animationIndex < 0
            ? app.slug.hashCode.abs() % 6
            : animationIndex,
        child: Card(
          margin: EdgeInsets.zero,
          child: InkWell(
            onTap: onTap,
            borderRadius: tokens.cardBorderRadius,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: KadakSpacing.lg,
                vertical: KadakSpacing.md,
              ),
              child: Row(
                children: [
                  AppIcon(app: app, tokens: tokens, size: 54),
                  const SizedBox(width: KadakSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            if (rank != null) ...[
                              RankingBadge(rank: rank!, tokens: tokens),
                              const SizedBox(width: KadakSpacing.sm),
                            ],
                            Expanded(
                              child: Text(
                                app.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: text.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            if (isNew) NewTodayBadge(tokens: tokens),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          app.tag.isEmpty ? app.description : app.tag,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.bodySmall,
                        ),
                        const SizedBox(height: KadakSpacing.sm),
                        Wrap(
                          spacing: KadakSpacing.sm,
                          runSpacing: KadakSpacing.xs,
                          children: [
                            KadakBadge(label: app.category, tokens: tokens),
                            KadakBadge(
                              label: app.platformLabel,
                              tokens: tokens,
                            ),
                            if (app.latestVersion != null)
                              KadakBadge(
                                label: 'v${app.latestVersion}',
                                tokens: tokens,
                              ),
                            if (installed?.installed == true)
                              KadakBadge(label: 'Installed', tokens: tokens),
                            KadakBadge(
                              label: app.pcOnly
                                  ? 'Available on PC'
                                  : app.hasDirectApk
                                  ? 'Direct APK • ${formatBytes(app.apkSizeBytes)}'
                                  : 'Official page',
                              tokens: tokens,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: KadakSpacing.md),
                  DownloadIconButton(
                    tokens: tokens,
                    icon: installed?.installed == true
                        ? Icons.open_in_new_rounded
                        : Icons.download_rounded,
                    tooltip: installed?.installed == true ? 'Open' : 'Download',
                    onPressed: installed?.installed == true
                        ? () =>
                              ref.read(installedAppsProvider.notifier).open(app)
                        : onDownload ?? onTap,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Glass jaisa dark card — pink border halka, glow sirf selected par.
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.tokens,
    required this.child,
    this.onTap,
    this.selected = false,
    this.padding = const EdgeInsets.all(KadakSpacing.lg),
  });

  final KadakTokens tokens;
  final Widget child;
  final VoidCallback? onTap;
  final bool selected;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final decoration = BoxDecoration(
      color: tokens.cardColor,
      gradient: tokens.shapeStyle == KadakShapeStyle.liquid
          ? LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                tokens.accent.withValues(alpha: 0.16),
                tokens.cardColor,
                tokens.accentSecondary.withValues(alpha: 0.14),
              ],
            )
          : null,
      borderRadius: tokens.cardBorderRadius,
      border: Border.all(
        color: selected ? tokens.accent.withValues(alpha: 0.8) : tokens.border,
        width: tokens.borderWidth,
      ),
      boxShadow: tokens.shadow(strong: selected),
    );
    final content = Container(
      decoration: decoration,
      padding: padding,
      child: child,
    );
    if (onTap == null) return content;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: tokens.cardBorderRadius,
        child: content,
      ),
    );
  }
}

/// Section heading + See All (reference style).
class KadakSectionHeader extends ConsumerWidget {
  const KadakSectionHeader({
    super.key,
    required this.title,
    required this.tokens,
    this.subtitle,
    this.icon,
    this.onViewAll,
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final KadakTokens tokens;
  final VoidCallback? onViewAll;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final headline = ref.watch(settingsProvider).headlineStyle;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        if (icon != null) ...[
          KadakFloating(
            amplitude: 2.5,
            child: Icon(icon, size: 21, color: tokens.accent),
          ),
          const SizedBox(width: KadakSpacing.sm),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: KadakAnimatedHeadline(
                  title: title,
                  tokens: tokens,
                  style: headline,
                  base: text.titleLarge,
                ),
              ),
              if (subtitle != null)
                Text(
                  subtitle!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.bodySmall,
                ),
            ],
          ),
        ),
        if (onViewAll != null)
          TextButton(
            onPressed: onViewAll,
            child: Text(
              'See All →',
              style: TextStyle(
                color: tokens.accent,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
      ],
    );
  }
}
