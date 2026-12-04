import 'package:flutter/material.dart';

class AppColors {
  static const olive = Color(0xFF4B5320);
  static const oliveDark = Color(0xFF2F3A1E);
  static const charcoal = Color(0xFF1F2326);
  static const surface = Color(0xFF2A2F33);
  static const gold = Color(0xFFC9A24B);
  static const muted = Color(0xFFB5BBA6);
}

/// الوضع الحالي (ليلي/نهاري). يتغير من شاشة الإعدادات.
final ValueNotifier<ThemeMode> themeMode = ValueNotifier(ThemeMode.dark);

bool _isDark(BuildContext c) => Theme.of(c).brightness == Brightness.dark;

Color mutedOf(BuildContext c) =>
    _isDark(c) ? AppColors.muted : const Color(0xFF5A604D);

Color accentOf(BuildContext c) =>
    _isDark(c) ? AppColors.gold : const Color(0xFF8A6D1E);

ThemeData _build({
  required Brightness brightness,
  required Color background,
  required Color surface,
}) {
  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    scaffoldBackgroundColor: background,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.olive,
      brightness: brightness,
    ).copyWith(
      primary: AppColors.olive,
      onPrimary: Colors.white,
      secondary: AppColors.gold,
      surface: surface,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.oliveDark,
      foregroundColor: Colors.white,
    ),
    navigationBarTheme: NavigationBarThemeData(backgroundColor: surface),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: surface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.olive),
      ),
    ),
  );
}

ThemeData buildDarkTheme() => _build(
      brightness: Brightness.dark,
      background: AppColors.charcoal,
      surface: AppColors.surface,
    );

ThemeData buildLightTheme() => _build(
      brightness: Brightness.light,
      background: const Color(0xFFF4F5F0),
      surface: Colors.white,
    );
