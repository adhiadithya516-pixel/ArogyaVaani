import 'package:flutter/material.dart';

class AppTheme {
  static const Color primaryColor = Color(0xFF00695C);
  static const Color primaryDark = Color(0xFF004D40);
  static const Color primarySurface = Color(0xFFE0F2F1);
  static const Color background = Color(0xFFF5F7F8);
  static const Color surface = Colors.white;
  static const Color textPrimary = Color(0xFF1A202C);
  static const Color textSecondary = Color(0xFF4A5568);
  static const Color errorColor = Color(0xFFC62828);
  static const Color warningColor = Color(0xFFEF6C00);

  static const double borderRadius = 16.0;
  static const double pagePadding = 16.0;
  static const double pagePaddingLarge = 22.0;
  static const double minTouchTarget = 48.0;
  static const double minTouchTargetLarge = 58.0;

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primaryColor,
        primary: primaryColor,
        surface: surface,
        error: errorColor,
      ),
      scaffoldBackgroundColor: background,
      appBarTheme: const AppBarTheme(
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      ),
      textTheme: const TextTheme(
        headlineMedium: TextStyle(
          fontSize: 26,
          fontWeight: FontWeight.bold,
          color: textPrimary,
        ),
        bodyLarge: TextStyle(fontSize: 20, color: textPrimary),
        bodyMedium: TextStyle(fontSize: 18, color: textPrimary),
      ),
    );
  }
}
