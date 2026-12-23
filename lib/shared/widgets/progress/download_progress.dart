import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utilities/format.dart';
import '../../../design_system/tokens/kadak_tokens.dart';
import '../../providers/app_providers.dart';
import 'download_animation.dart';

/// Asal download progress — percent/speed/size sab measured, fake nahi.
class DownloadProgressBar extends ConsumerWidget {
  const DownloadProgressBar({
    super.key,
    required this.tokens,
    required this.downloadedBytes,
    required this.totalBytes,
    required this.speedBytesPerSecond,
  });

  final KadakTokens tokens;
  final int downloadedBytes;
  final int? totalBytes;
  final double speedBytesPerSecond;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final total = totalBytes;
    final fraction = (total != null && total > 0)
        ? (downloadedBytes / total).clamp(0.0, 1.0)
        : null;
    final style = ref.watch(settingsProvider).downloadStyle;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        KadakDownloadAnimation(
          tokens: tokens,
          style: style,
          fraction: fraction,
          size: 56,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              ClipRRect(
                borderRadius: tokens.buttonBorderRadius,
                child: LinearProgressIndicator(
                  value: fraction,
                  minHeight: 7,
                  backgroundColor: tokens.surfaceRaised,
                  color: tokens.accent,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                [
                  if (fraction != null)
                    '${(fraction * 100).toStringAsFixed(0)}%',
                  '${formatBytes(downloadedBytes)} / ${formatBytes(total)}',
                  if (speedBytesPerSecond > 0)
                    '${formatBytes(speedBytesPerSecond.round())}/s',
                ].join('  •  '),
                style: TextStyle(color: tokens.textSecondary, fontSize: 12),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
