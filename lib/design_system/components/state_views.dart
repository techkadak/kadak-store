import 'package:flutter/material.dart';

import '../../app/configuration/app_config.dart';
import '../tokens/kadak_tokens.dart';

class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    required this.tokens,
    this.subtitle,
    this.onViewAll,
  });

  final String title;
  final String? subtitle;
  final KadakTokens tokens;
  final VoidCallback? onViewAll;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: text.titleLarge),
              if (subtitle != null) Text(subtitle!, style: text.bodySmall),
            ],
          ),
        ),
        if (onViewAll != null)
          TextButton(onPressed: onViewAll, child: const Text('Sab dekho')),
      ],
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.tokens,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final KadakTokens tokens;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(KadakSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: Image.asset(
                KadakAssets.emptyState,
                width: 132,
                height: 132,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Icon(
                  Icons.inbox_outlined,
                  size: 48,
                  color: tokens.textMuted,
                ),
              ),
            ),
            const SizedBox(height: KadakSpacing.md),
            Text(title, style: text.titleMedium, textAlign: TextAlign.center),
            const SizedBox(height: KadakSpacing.sm),
            Text(message, style: text.bodyMedium, textAlign: TextAlign.center),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: KadakSpacing.lg),
              FilledButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}
