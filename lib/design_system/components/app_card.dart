import 'package:flutter/material.dart';

import '../../core/utilities/format.dart';
import '../../shared/models/catalog_app.dart';
import '../../shared/widgets/app_icon.dart';
import '../tokens/kadak_tokens.dart';

/// Compact app card — asal icon, naam, ek line fayda, sach chips.
/// Fake rating/count kabhi nahi.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.app,
    required this.tokens,
    required this.onTap,
    this.crown = false,
  });

  final CatalogApp app;
  final KadakTokens tokens;
  final VoidCallback onTap;
  final bool crown;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(KadakSpacing.cardRadius),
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
    );
  }

  Widget _chip(String label, Color bg, Color fg) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: bg,
      borderRadius: BorderRadius.circular(999),
    ),
    child: Text(
      label,
      style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.w700),
    ),
  );
}
