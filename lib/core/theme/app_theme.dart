import 'package:flutter/material.dart';

class AppTheme {
  const AppTheme._();

  static const Color bgPrimary = Color(0xFF0A0E17);
  static const Color bgSurface = Color(0xFF121826);
  static const Color bgCard = Color(0xFF1A2235);
  static const Color accentCyan = Color(0xFF22D3EE);
  static const Color accentIndigo = Color(0xFF6366F1);
  static const Color textPrimary = Color(0xFFF8FAFC);
  static const Color textSecondary = Color(0xFF94A3B8);

  static const Color levelSafe = Color(0xFF10B981);
  static const Color levelCaution = Color(0xFFF59E0B);
  static const Color levelHigh = Color(0xFFF97316);
  static const Color levelCritical = Color(0xFFEF4444);

  static ThemeData darkTheme() {
    final scheme = ColorScheme.fromSeed(
      seedColor: accentCyan,
      brightness: Brightness.dark,
      surface: bgSurface,
      primary: accentCyan,
      secondary: accentIndigo,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: bgPrimary,
      cardColor: bgCard,
      appBarTheme: const AppBarTheme(
        backgroundColor: bgPrimary,
        elevation: 0,
        centerTitle: false,
        foregroundColor: textPrimary,
      ),
      textTheme: const TextTheme(
        headlineSmall: TextStyle(
          color: textPrimary,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
        ),
        titleMedium: TextStyle(
          color: textPrimary,
          fontWeight: FontWeight.w600,
        ),
        bodyLarge: TextStyle(color: textPrimary, fontSize: 16, height: 1.4),
        bodyMedium: TextStyle(color: textSecondary, fontSize: 14, height: 1.4),
      ),
    );
  }
}
