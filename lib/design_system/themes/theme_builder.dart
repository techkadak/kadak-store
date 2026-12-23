import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../tokens/kadak_tokens.dart';
import '../typography/kadak_typography.dart';

/// Poora ThemeData theme tokens se banta hai — card, button, chip, input,
/// dialog, sheet, nav, progress, slider, switch sab theme ki shape aur
/// rang lete hain. Scaffold transparent hai kyunki peeche
/// ThemedBackground theme ka effect paint karta hai.
ThemeData buildKadakTheme(KadakTokens t, String fontFamily) {
  final scheme =
      ColorScheme.fromSeed(
        seedColor: t.accent,
        brightness: t.brightness,
      ).copyWith(
        primary: t.accent,
        onPrimary: t.onAccent,
        secondary: t.accentSecondary,
        surface: t.surface,
        onSurface: t.textPrimary,
        error: t.error,
      );
  final shape = RoundedRectangleBorder(
    borderRadius: t.cardBorderRadius,
    side: BorderSide(color: t.border, width: t.borderWidth),
  );
  final buttonShape = RoundedRectangleBorder(
    borderRadius: t.buttonBorderRadius,
    side: t.hardShadow
        ? BorderSide(color: t.border, width: t.borderWidth)
        : BorderSide.none,
  );
  return ThemeData(
    useMaterial3: true,
    brightness: t.brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: Colors.transparent,
    canvasColor: t.background,
    fontFamily: t.bodyFontFamily ?? fontFamily,
    textTheme: kadakTextTheme(t, fontFamily),
    iconTheme: IconThemeData(color: t.textSecondary, size: 22),
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      foregroundColor: t.textPrimary,
      elevation: 0,
      centerTitle: false,
      systemOverlayStyle: t.isLight
          ? SystemUiOverlayStyle.dark
          : SystemUiOverlayStyle.light,
      titleTextStyle: TextStyle(
        fontFamily: t.headingFontFamily ?? fontFamily,
        fontSize: 20,
        fontWeight: t.headingWeight,
        color: t.textPrimary,
        letterSpacing: t.headingLetterSpacing,
      ),
    ),
    cardTheme: CardThemeData(
      color: t.cardColor,
      elevation: 0,
      shadowColor: t.accent.withValues(alpha: t.glowAlpha),
      shape: shape,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: t.accent,
        foregroundColor: t.onAccent,
        minimumSize: const Size(0, KadakSpacing.buttonHeight),
        shape: buttonShape,
        textStyle: TextStyle(
          fontFamily: t.headingFontFamily ?? fontFamily,
          fontSize: 15,
          fontWeight: FontWeight.w700,
          letterSpacing: t.headingLetterSpacing * 0.5,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: t.textPrimary,
        side: BorderSide(color: t.border, width: t.borderWidth),
        minimumSize: const Size(0, KadakSpacing.buttonHeight),
        shape: buttonShape,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: t.accent),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: t.raisedColor,
      selectedColor: t.accent.withValues(alpha: 0.25),
      labelStyle: TextStyle(color: t.textPrimary, fontSize: 13),
      side: BorderSide(color: t.border, width: t.borderWidth),
      shape: RoundedRectangleBorder(borderRadius: t.buttonBorderRadius),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: t.cardColor,
      hintStyle: TextStyle(color: t.textMuted),
      border: OutlineInputBorder(
        borderRadius: t.buttonBorderRadius,
        borderSide: BorderSide(color: t.border, width: t.borderWidth),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: t.buttonBorderRadius,
        borderSide: BorderSide(color: t.border, width: t.borderWidth),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: t.buttonBorderRadius,
        borderSide: BorderSide(color: t.accent, width: t.borderWidth + 0.6),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: t.surface,
      surfaceTintColor: Colors.transparent,
      shape: shape,
      titleTextStyle: TextStyle(
        fontFamily: t.headingFontFamily ?? fontFamily,
        fontSize: 19,
        fontWeight: t.headingWeight,
        color: t.textPrimary,
        letterSpacing: t.headingLetterSpacing * 0.5,
      ),
      contentTextStyle: TextStyle(color: t.textSecondary, fontSize: 14),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: t.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(t.cardRadius)),
        side: BorderSide(color: t.border, width: t.borderWidth),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: t.backgroundElevated.withValues(alpha: t.surfaceAlpha),
      indicatorColor: t.accent.withValues(alpha: 0.22),
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return TextStyle(
          fontSize: 11,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          color: selected ? t.textPrimary : t.textSecondary,
        );
      }),
      iconTheme: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return IconThemeData(
          size: 22,
          color: selected ? t.accent : t.textSecondary,
        );
      }),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: t.accent,
      linearTrackColor: t.surfaceRaised,
      circularTrackColor: t.surfaceRaised,
    ),
    sliderTheme: SliderThemeData(
      activeTrackColor: t.accent,
      thumbColor: t.accent,
      inactiveTrackColor: t.surfaceRaised,
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (states) =>
            states.contains(WidgetState.selected) ? t.onAccent : t.textMuted,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (states) =>
            states.contains(WidgetState.selected) ? t.accent : t.surfaceRaised,
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: t.surfaceRaised,
      contentTextStyle: TextStyle(color: t.textPrimary),
      shape: shape,
      behavior: SnackBarBehavior.floating,
    ),
    listTileTheme: ListTileThemeData(
      iconColor: t.accent,
      textColor: t.textPrimary,
      shape: shape,
    ),
    dividerTheme: DividerThemeData(color: t.border, thickness: 1),
    pageTransitionsTheme: PageTransitionsTheme(
      builders: {
        for (final platform in TargetPlatform.values)
          platform: _KadakPageTransitions(t),
      },
    ),
  );
}

/// Page transition bhi theme hisaab — pixel/arcade tez, glass/liquid
/// naram, cinematic lamba. Reduced-motion par system setting chalti hai.
class _KadakPageTransitions extends PageTransitionsBuilder {
  const _KadakPageTransitions(this.tokens);
  final KadakTokens tokens;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    final curved = CurvedAnimation(
      parent: animation,
      curve: tokens.animationCurve,
    );
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.025),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      ),
    );
  }
}
