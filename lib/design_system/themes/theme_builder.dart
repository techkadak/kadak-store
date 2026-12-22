import 'package:flutter/material.dart';

import '../tokens/kadak_tokens.dart';
import '../typography/kadak_typography.dart';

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
  return ThemeData(
    useMaterial3: true,
    brightness: t.brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: t.background,
    fontFamily: fontFamily,
    textTheme: kadakTextTheme(t, fontFamily),
    appBarTheme: AppBarTheme(
      backgroundColor: t.background,
      foregroundColor: t.textPrimary,
      elevation: 0,
      centerTitle: false,
    ),
    cardTheme: CardThemeData(
      color: t.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(KadakSpacing.cardRadius),
        side: BorderSide(color: t.border),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: t.accent,
        foregroundColor: t.onAccent,
        minimumSize: const Size(0, KadakSpacing.buttonHeight),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: t.surfaceRaised,
      labelStyle: TextStyle(color: t.textPrimary, fontSize: 13),
      side: BorderSide(color: t.border),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: t.surface,
      hintStyle: TextStyle(color: t.textMuted),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(999),
        borderSide: BorderSide(color: t.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(999),
        borderSide: BorderSide(color: t.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(999),
        borderSide: BorderSide(color: t.accent),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: t.backgroundElevated,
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
    dividerTheme: DividerThemeData(color: t.border, thickness: 1),
  );
}
