import 'package:flutter/material.dart';

/// The app's blue palette, in light and dark variants.
class AppPalette {
  const AppPalette({
    required this.page,
    required this.card,
    required this.appBar,
    required this.input,
    required this.border,
    required this.heading,
    required this.body,
    required this.muted,
    required this.accent,
  });

  final Color page;
  final Color card;
  final Color appBar;
  final Color input;
  final Color border;
  final Color heading;
  final Color body;
  final Color muted;

  /// Text and icons on outlined buttons and links.
  final Color accent;

  static const seed = Color(0xFF2D6BFF);

  static const light = AppPalette(
    page: Color(0xFFEAF1FF),
    card: Color(0xFFFDFEFF),
    appBar: Color(0xFFF7FAFF),
    input: Color(0xFFF7FAFF),
    border: Color(0xFFC9D7F2),
    heading: Color(0xFF163153),
    body: Color(0xFF29476E),
    muted: Color(0xFF5B7192),
    accent: Color(0xFF214C9B),
  );

  static const dark = AppPalette(
    page: Color(0xFF0B111C),
    card: Color(0xFF141D2D),
    appBar: Color(0xFF101827),
    input: Color(0xFF1A2538),
    border: Color(0xFF283852),
    heading: Color(0xFFE6EEFF),
    body: Color(0xFFC2D0E8),
    muted: Color(0xFF8B9EC0),
    accent: Color(0xFF9DBBFF),
  );
}

ThemeData buildTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final palette = dark ? AppPalette.dark : AppPalette.light;
  const seed = AppPalette.seed;
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(8));

  return ThemeData(
    colorScheme: ColorScheme.fromSeed(
      seedColor: seed,
      brightness: brightness,
      surface: palette.card,
      outlineVariant: palette.border,
    ),
    scaffoldBackgroundColor: palette.page,
    useMaterial3: true,
    appBarTheme: AppBarTheme(
      backgroundColor: palette.appBar,
      foregroundColor: palette.heading,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: palette.card,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.all(Radius.circular(8)),
        side: BorderSide(color: palette.border),
      ),
    ),
    dialogTheme: DialogThemeData(backgroundColor: palette.card),
    dividerTheme: DividerThemeData(color: palette.border, thickness: 1),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: seed,
        foregroundColor: Colors.white,
        disabledBackgroundColor:
            dark ? const Color(0xFF26365A) : const Color(0xFFADC5FF),
        disabledForegroundColor: Colors.white70,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        shape: shape,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: palette.accent,
        side: BorderSide(color: palette.border),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        shape: shape,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: palette.accent,
        shape: shape,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: palette.input,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: palette.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: palette.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: seed, width: 1.4),
      ),
      labelStyle: TextStyle(color: palette.muted),
    ),
    listTileTheme: ListTileThemeData(
      iconColor: dark ? palette.accent : seed,
      textColor: palette.heading,
    ),
    textTheme: TextTheme(
      headlineMedium: TextStyle(
        color: palette.heading,
        fontWeight: FontWeight.w700,
      ),
      titleMedium: TextStyle(
        color: palette.heading,
        fontWeight: FontWeight.w600,
      ),
      bodyLarge: TextStyle(color: palette.body),
      bodyMedium: TextStyle(color: palette.body),
      bodySmall: TextStyle(color: palette.muted),
    ),
  );
}
