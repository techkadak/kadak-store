import 'package:flutter/material.dart';

import '../../../core/utilities/format.dart';
import '../../../design_system/tokens/kadak_tokens.dart';
import '../../models/catalog_app.dart';
import '../app_icon.dart';
import '../badges/kadak_badges.dart';
import '../buttons/kadak_buttons.dart';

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
  });

  final CatalogApp app;
  final KadakTokens tokens;
  final VoidCallback onTap;
  final VoidCallback? onDownload;
  final bool isNew;
  final int? rank;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(KadakSpacing.cardRadius),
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
                        if (app.latestVersion != null)
                          KadakBadge(
                            label: 'v${app.latestVersion}',
                            tokens: tokens,
                          ),
                        KadakBadge(
                          label: app.hasDirectApk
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
      color: tokens.surface.withValues(alpha: 0.92),
      borderRadius: BorderRadius.circular(KadakSpacing.cardRadius),
      border: Border.all(
        color: selected ? tokens.accent.withValues(alpha: 0.8) : tokens.border,
      ),
      boxShadow: selected
          ? [
              BoxShadow(
                color: tokens.accent.withValues(alpha: 0.28),
                blurRadius: 18,
                spreadRadius: 1,
              ),
            ]
          : null,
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
        borderRadius: BorderRadius.circular(KadakSpacing.cardRadius),
        child: content,
      ),
    );
  }
}

/// Section heading + See All (reference style).
class KadakSectionHeader extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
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
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: text.titleLarge?.copyWith(fontWeight: FontWeight.w800),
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
