import 'package:flutter/material.dart';

import '../../design_system/tokens/kadak_tokens.dart';
import '../launch/cinematic_launch.dart';

export '../launch/cinematic_launch.dart'
    show SocialPopupSequence, SocialFlipTransition, isSafeSocialUrl;

/// Purana naam — ab ye Instagram → YouTube → Telegram 3D flip
/// sequence chalata hai (cinematic_launch.dart). Session mein ek baar.
abstract final class FollowLikePopupController {
  static void resetForTest() => SocialPopupController.resetForTest();

  static bool get shownThisSession => SocialPopupController.shownThisSession;

  static Future<bool> showIfNeeded(
    BuildContext context, {
    required KadakTokens tokens,
    bool reduceMotion = false,
  }) => SocialPopupController.showIfNeeded(
    context,
    tokens: tokens,
    reduceMotion: reduceMotion,
  );
}

Future<bool> openSocialUrl(String value) => SocialLinkLauncher.open(value);
