import 'package:flutter/material.dart';

/// Colours taken from the web app: dark navy sidebar, blue accent, soft grey page background.
class AppColors {
  static const navy = Color(0xFF0F1B3D);
  static const blue = Color(0xFF2563EB);
  static const page = Color(0xFFF4F6FB);
  static const ink = Color(0xFF111A2E);

  // Added for the translation/auth screens
  static const muted = Color(0xFF6B7280); // secondary text, hints, labels
  static const line = Color(0xFFE2E8F0);  // borders and dividers
  static const soft = Color(0xFFEEF2FF);  // light tinted background (fields, chips)
}

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.blue,
    primary: AppColors.blue,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.page,
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.navy,
      foregroundColor: Colors.white,
      elevation: 0,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(50),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
    navigationBarTheme: const NavigationBarThemeData(
      backgroundColor: Colors.white,
    ),
  );
}
