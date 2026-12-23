import 'package:flutter/material.dart';

import '../../../design_system/tokens/kadak_tokens.dart';
import '../effects/kadak_effects.dart';

/// Primary pink button — loading/disabled/press feedback ke saath.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.tokens,
    this.onPressed,
    this.icon,
    this.loading = false,
  });

  final String label;
  final KadakTokens tokens;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return KadakPressEffect(
      tokens: tokens,
      child: Semantics(
        button: true,
        label: label,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: tokens.gradientButton
                ? LinearGradient(colors: tokens.accentGradient)
                : null,
            borderRadius: tokens.buttonBorderRadius,
            boxShadow: tokens.shadow(),
          ),
          child: FilledButton(
            onPressed: loading ? null : onPressed,
            style: FilledButton.styleFrom(
              backgroundColor: tokens.gradientButton
                  ? Colors.transparent
                  : tokens.accent,
              shadowColor: Colors.transparent,
              foregroundColor: tokens.onAccent,
              minimumSize: const Size.fromHeight(KadakSpacing.buttonHeight),
              shape: RoundedRectangleBorder(
                borderRadius: tokens.buttonBorderRadius,
                side: tokens.hardShadow
                    ? BorderSide(
                        color: tokens.border,
                        width: tokens.borderWidth,
                      )
                    : BorderSide.none,
              ),
            ),
            child: loading
                ? SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.4,
                      color: tokens.onAccent,
                    ),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (icon != null) ...[
                        Icon(icon, size: 19),
                        const SizedBox(width: KadakSpacing.sm),
                      ],
                      Flexible(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

class SecondaryButton extends StatelessWidget {
  const SecondaryButton({
    super.key,
    required this.label,
    required this.tokens,
    this.onPressed,
    this.icon,
  });

  final String label;
  final KadakTokens tokens;
  final VoidCallback? onPressed;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return KadakPressEffect(
      tokens: tokens,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: tokens.textPrimary,
          side: BorderSide(color: tokens.border, width: tokens.borderWidth),
          minimumSize: const Size.fromHeight(KadakSpacing.buttonHeight),
          shape: RoundedRectangleBorder(
            borderRadius: tokens.buttonBorderRadius,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 19),
              const SizedBox(width: KadakSpacing.sm),
            ],
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Card par chhota download gol button (reference style).
class DownloadIconButton extends StatelessWidget {
  const DownloadIconButton({
    super.key,
    required this.tokens,
    required this.onPressed,
    this.icon = Icons.download_rounded,
    this.tooltip = 'Download',
  });

  final KadakTokens tokens;
  final VoidCallback onPressed;
  final IconData icon;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    return KadakPressEffect(
      tokens: tokens,
      scaleDown: 0.9,
      child: Semantics(
        button: true,
        label: tooltip,
        child: Material(
          color: tokens.accent.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(tokens.cardRadius * 0.7),
          child: InkWell(
            onTap: onPressed,
            borderRadius: BorderRadius.circular(tokens.cardRadius * 0.7),
            child: Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(tokens.cardRadius * 0.7),
                border: Border.all(
                  color: tokens.accent.withValues(alpha: 0.55),
                  width: tokens.borderWidth,
                ),
              ),
              child: Icon(icon, color: tokens.accent, size: 22),
            ),
          ),
        ),
      ),
    );
  }
}
