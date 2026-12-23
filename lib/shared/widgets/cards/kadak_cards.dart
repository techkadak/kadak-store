import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utilities/format.dart';
import '../../../design_system/tokens/kadak_tokens.dart';
import '../../models/catalog_app.dart';
import '../app_icon.dart';
import '../badges/kadak_badges.dart';
import '../../providers/app_providers.dart';
import '../buttons/kadak_buttons.dart';
import 'card_animation.dart';

/// Reference style compact app row — icon, naam, fayda, badges, download.
class CompactAppCard extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return AnimatedKadakCard(
      tokens: tokens,
      index: animationIndex < 0 ? app.slug.hashCode.abs() % 6 : animationIndex,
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
                          KadakBadge(label: app.platformLabel, tokens: tokens),
                          if (app.latestVersion != null)
                            KadakBadge(
                              label: 'v${app.latestVersion}',
                              tokens: tokens,
                            ),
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
                  onPressed: onDownload ?? onTap,
                ),
              ],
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
          Icon(icon, size: 21, color: tokens.accent),
          const SizedBox(width: KadakSpacing.sm),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _HeadlineText(
                title: title,
                tokens: tokens,
                style: headline,
                base: text.titleLarge,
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

/// 5 headline styles — bold, serif, neon glow, outline, marker.
class _HeadlineText extends StatelessWidget {
  const _HeadlineText({
    required this.title,
    required this.tokens,
    required this.style,
    required this.base,
  });

  final String title;
  final KadakTokens tokens;
  final KadakHeadlineStyle style;
  final TextStyle? base;

  @override
  Widget build(BuildContext context) {
    final size = base?.fontSize ?? 19;
    final textStyle = switch (style) {
      KadakHeadlineStyle.bold => base?.copyWith(fontWeight: FontWeight.w900),
      KadakHeadlineStyle.serif => base?.copyWith(
        fontFamily: 'serif',
        fontWeight: FontWeight.w700,
        letterSpacing: 0.2,
      ),
      KadakHeadlineStyle.neonGlow => base?.copyWith(
        fontWeight: FontWeight.w900,
        color: tokens.accent,
        shadows: [
          Shadow(color: tokens.accent.withValues(alpha: 0.8), blurRadius: 14),
          Shadow(
            color: tokens.accentSecondary.withValues(alpha: 0.6),
            blurRadius: 26,
          ),
        ],
      ),
      KadakHeadlineStyle.outline => TextStyle(
        fontSize: size,
        fontWeight: FontWeight.w900,
        letterSpacing: 0.6,
        foreground: Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.3
          ..color = tokens.textPrimary,
      ),
      KadakHeadlineStyle.marker => base?.copyWith(
        fontWeight: FontWeight.w900,
        color: tokens.isLight ? tokens.textPrimary : tokens.onAccent,
      ),
    };
    final text = Text(
      title,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: textStyle,
    );
    if (style != KadakHeadlineStyle.marker) return text;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: tokens.accent,
        borderRadius: BorderRadius.circular(6),
        boxShadow: tokens.hardShadow ? tokens.shadow() : null,
      ),
      child: text,
    );
  }
}
