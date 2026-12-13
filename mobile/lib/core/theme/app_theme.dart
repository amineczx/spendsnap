import 'package:flutter/material.dart';

/// Status colours, always shown with an icon or a label.
abstract final class AppColors {
  static bool _dark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static Color good(BuildContext context) =>
      _dark(context) ? const Color(0xFF4CC96A) : const Color(0xFF0B7A24);

  static Color warning(BuildContext context) =>
      _dark(context) ? const Color(0xFFFBB315) : const Color(0xFFC25E00);

  static Color critical(BuildContext context) =>
      _dark(context) ? const Color(0xFFEB6263) : const Color(0xFFC62828);
}

abstract final class AppTheme {
  static const seed = Color(0xFF1B7F4B);

  static ThemeData get light => _build(Brightness.light);
  static ThemeData get dark => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final colors = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: brightness,
    );
    final radius = BorderRadius.circular(14);
    OutlineInputBorder border(BorderSide side) =>
        OutlineInputBorder(borderRadius: radius, borderSide: side);
    return ThemeData(
      colorScheme: colors,
      appBarTheme: const AppBarTheme(centerTitle: false),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colors.surfaceContainerHighest.withValues(alpha: 0.5),
        border: border(BorderSide.none),
        focusedBorder: border(BorderSide(color: colors.primary, width: 2)),
        errorBorder: border(BorderSide(color: colors.error)),
        focusedErrorBorder: border(BorderSide(color: colors.error, width: 2)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(borderRadius: radius),
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: colors.surfaceContainerLow,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
    );
  }
}
