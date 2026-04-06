import 'package:flutter/material.dart';

class AppTheme {
  // Core colors
  static const Color gold = Color(0xFFFFD700);
  static const Color goldDark = Color(0xFFB8860B);
  static const Color goldLight = Color(0xFFFFE55C);
  static const Color goldFaint = Color(0x1AFFD700);
  static const Color goldSubtle = Color(0x33FFD700);

  // Backgrounds
  static const Color bgPrimary = Color(0xFF0D0D0D);
  static const Color bgSecondary = Color(0xFF1A1A1A);
  static const Color bgCard = Color(0xFF1E1E1E);
  static const Color bgCardAlt = Color(0xFF242424);

  // Text
  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFFAAAAAA);
  static const Color textMuted = Color(0xFF666666);

  // Semantic
  static const Color up = Color(0xFF4CAF50);
  static const Color down = Color(0xFFEF5350);

  // Border
  static const Color border = Color(0xFF2A2A2A);
  static const Color borderGold = Color(0x66FFD700);

  static ThemeData get theme => ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: bgPrimary,
        colorScheme: const ColorScheme.dark(
          primary: gold,
          secondary: goldDark,
          background: bgPrimary,
          surface: bgCard,
        ),
        useMaterial3: true,
        bottomNavigationBarTheme: const BottomNavigationBarThemeData(
          backgroundColor: bgSecondary,
          selectedItemColor: gold,
          unselectedItemColor: Color(0xFF555555),
          elevation: 0,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: bgPrimary,
          elevation: 0,
          scrolledUnderElevation: 0,
        ),
        dividerColor: border,
      );
}
