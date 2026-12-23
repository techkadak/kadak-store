import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utilities/format.dart';
import '../../shared/models/catalog_app.dart';
import '../../shared/widgets/app_icon.dart';
import '../../shared/widgets/cards/card_animation.dart';
import '../tokens/kadak_tokens.dart';

/// Compact app card — asal icon, naam, ek line fayda, sach chips.
/// Fake rating/count kabhi nahi.
class AppCard extends ConsumerWidget {
  const AppCard({
    super.key,
    required this.app,
    required this.tokens,
    required this.onTap,
    this.crown = false,
    this.animationIndex = -1,
  });

  final CatalogApp app;
  final KadakTokens tokens;
  final VoidCallback onTap;
  final bool crown;
  final int animationIndex;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
            padding: const EdgeInsets.all(KadakSpacing.lg),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppIcon(app: app, tokens: tokens),
                const SizedBox(width: KadakSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          if (crown) ...[
                            Icon(
                              Icons.workspace_premium,
                              size: 18,
                              color: tokens.warning,
                            ),
                            const SizedBox(width: KadakSpacing.xs),
                          ],
                          Expanded(
                            child: Text(
                              app.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: text.titleMedium,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        app.tag.isEmpty ? app.description : app.tag,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: text.bodySmall,
                      ),
                      const SizedBox(height: KadakSpacing.sm),
                      Wrap(
                        spacing: KadakSpacing.sm,
                        runSpacing: KadakSpacing.xs,
                        children: [
                          _chip('FREE ₹0', tokens.accent, tokens.onAccent),
                          _chip(
                            app.category,
                            tokens.surfaceRaised,
                            tokens.textSecondary,
                          ),
                          _chip(
                            app.hasDirectApk
                                ? 'Direct APK • ${formatBytes(app.apkSizeBytes)}'
                                : 'Official page',
                            tokens.surfaceRaised,
                            tokens.textSecondary,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _chip(String label, Color bg, Color fg) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: bg,
      borderRadius: tokens.buttonBorderRadius,
    ),
    child: Text(
      label,
      style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.w700),
    ),
  );
}
