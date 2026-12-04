import 'package:flutter/material.dart';

class AppColors {
  static const olive = Color(0xFF4B5320);
  static const oliveDark = Color(0xFF2F3A1E);
  static const charcoal = Color(0xFF1F2326);
  static const surface = Color(0xFF2A2F33);
  static const gold = Color(0xFFC9A24B);
  static const muted = Color(0xFFB5BBA6);
}

ThemeData buildTheme() {
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: AppColors.charcoal,
    colorScheme: const ColorScheme.dark(
      primary: AppColors.olive,
      onPrimary: Colors.white,
      secondary: AppColors.gold,
      surface: AppColors.surface,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.oliveDark,
      foregroundColor: Colors.white,
    ),
    navigationBarTheme: const NavigationBarThemeData(
      backgroundColor: AppColors.surface,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.olive),
      ),
    ),
  );
}
