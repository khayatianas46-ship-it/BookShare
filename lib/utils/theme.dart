import 'package:flutter/material.dart';

const Color navy = Color(0xFF142D4E);

/// Couleurs proposées pour la bibliothèque. La première est celle des
/// maquettes.
const List<Color> libraryColors = [
  Color(0xFF245B91),
  Color(0xFF2E7D5B),
  Color(0xFF8A4B2F),
  Color(0xFF6A4C93),
];

ThemeData buildTheme(Color seed, Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final base = ColorScheme.fromSeed(seedColor: seed, brightness: brightness);
  final scheme = dark
      ? base.copyWith(surface: const Color(0xFF1A2430))
      : base.copyWith(primary: seed, surface: Colors.white);
  final background =
      dark ? const Color(0xFF0F1720) : const Color(0xFFF5F7FA);
  final titleColor = dark ? Colors.white : navy;
  final radius = BorderRadius.circular(14);

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: background,
    appBarTheme: AppBarTheme(
      backgroundColor: background,
      foregroundColor: titleColor,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: scheme.surface,
      border: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: scheme.outlineVariant),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: scheme.outlineVariant),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 46),
        shape: RoundedRectangleBorder(borderRadius: radius),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 46),
        shape: RoundedRectangleBorder(borderRadius: radius),
      ),
    ),
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
    ),
  );
}
