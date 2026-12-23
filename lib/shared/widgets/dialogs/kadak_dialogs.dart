import 'package:flutter/material.dart';

import '../../../design_system/tokens/kadak_tokens.dart';
import '../buttons/kadak_buttons.dart';

/// Premium update pop-up — asal version/size/changelog ke saath.
Future<void> showUpdateDialog(
  BuildContext context, {
  required KadakTokens tokens,
  required String appName,
  required String latestVersion,
  String? installedVersion,
  String? changelog,
  String? sizeLabel,
  required VoidCallback onDownload,
  VoidCallback? onLater,
}) {
  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: tokens.surface,
      shape: RoundedRectangleBorder(
        borderRadius: tokens.cardBorderRadius,
        side: BorderSide(color: tokens.border, width: tokens.borderWidth),
      ),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'NEW UPDATE AVAILABLE',
            style: TextStyle(
              color: tokens.accent,
              fontSize: 12,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 6),
          Text(appName, style: const TextStyle(fontWeight: FontWeight.w800)),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            installedVersion == null
                ? 'Latest version: $latestVersion'
                : 'Installed: $installedVersion  →  Latest: $latestVersion',
          ),
          if (sizeLabel != null) Text('Size: $sizeLabel'),
          if (changelog != null && changelog.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Text(
              "What's New",
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 160),
              child: SingleChildScrollView(child: Text(changelog)),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () {
            Navigator.of(context).pop();
            onLater?.call();
          },
          child: const Text('Later'),
        ),
        FilledButton(
          onPressed: () {
            Navigator.of(context).pop();
            onDownload();
          },
          child: const Text('Update Now'),
        ),
      ],
    ),
  );
}

Future<bool> showConfirmDialog(
  BuildContext context, {
  required KadakTokens tokens,
  required String title,
  required String message,
  String confirmLabel = 'Haan, karo',
  String cancelLabel = 'Nahi',
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: tokens.surface,
      shape: RoundedRectangleBorder(
        borderRadius: tokens.cardBorderRadius,
        side: BorderSide(color: tokens.border, width: tokens.borderWidth),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(cancelLabel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return result ?? false;
}

Future<void> showInfoDialog(
  BuildContext context, {
  required KadakTokens tokens,
  required String title,
  required String message,
}) {
  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: tokens.surface,
      shape: RoundedRectangleBorder(
        borderRadius: tokens.cardBorderRadius,
        side: BorderSide(color: tokens.border, width: tokens.borderWidth),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
      content: SingleChildScrollView(child: Text(message)),
      actions: [
        PrimaryButton(
          label: 'Samajh gaya',
          tokens: tokens,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    ),
  );
}
