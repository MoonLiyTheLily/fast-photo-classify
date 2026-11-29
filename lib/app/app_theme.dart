import 'package:flutter/material.dart';

ThemeData photoTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final scheme =
      ColorScheme.fromSeed(
        seedColor: const Color(0xFF356AE6),
        brightness: brightness,
      ).copyWith(
        primary: dark ? const Color(0xFF9DB9F5) : const Color(0xFF356AE6),
        surface: dark ? const Color(0xFF121212) : const Color(0xFFF7F7F8),
        surfaceContainerLowest: dark ? const Color(0xFF0D0D0D) : Colors.white,
        surfaceContainerLow: dark
            ? const Color(0xFF181818)
            : const Color(0xFFF1F1F3),
        surfaceContainer: dark ? const Color(0xFF1E1E1E) : Colors.white,
        surfaceContainerHigh: dark
            ? const Color(0xFF252525)
            : const Color(0xFFECEDEF),
        surfaceContainerHighest: dark
            ? const Color(0xFF2D2D2D)
            : const Color(0xFFE3E4E7),
        onSurface: dark ? const Color(0xFFF0F0F0) : const Color(0xFF202124),
        onSurfaceVariant: dark
            ? const Color(0xFFAAAAAA)
            : const Color(0xFF69696E),
        outline: dark ? const Color(0xFF484848) : const Color(0xFFC7C8CC),
        outlineVariant: dark
            ? const Color(0xFF303030)
            : const Color(0xFFE0E0E3),
        surfaceTint: Colors.transparent,
      );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: scheme.surface,
    dividerColor: scheme.outlineVariant,
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      foregroundColor: scheme.onSurface,
      scrolledUnderElevation: 0,
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: scheme.surfaceContainerLow,
      modalBackgroundColor: scheme.surfaceContainerLow,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
    ),
    dividerTheme: DividerThemeData(color: scheme.outlineVariant, thickness: 1),
    chipTheme: ChipThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      side: BorderSide(color: scheme.outlineVariant),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: scheme.surfaceContainer,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
    ),
    listTileTheme: ListTileThemeData(iconColor: scheme.onSurfaceVariant),
    textTheme: TextTheme(
      bodySmall: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
      headlineMedium: const TextStyle(
        fontSize: 26,
        fontWeight: FontWeight.w700,
        letterSpacing: -.6,
      ),
    ),
  );
}
