import 'package:flutter/material.dart';

class PhColors {
  static const Color blue = Color(0xFF003B7B);
  static const Color green = Color(0xFF008A45);
  static const Color bg = Color(0xFFF8F9FA);
  static const Color red = Color(0xFFE53E3E);
  static const Color greyText = Color(0xFF6B7280);
}

class PhTheme {
  static ThemeData get light => ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: Colors.white,
        colorScheme: ColorScheme.fromSeed(
          seedColor: PhColors.blue,
          primary: PhColors.blue,
          secondary: PhColors.green,
          surface: PhColors.bg,
        ),
        fontFamily: 'Geist',
        textTheme: const TextTheme(
          displayLarge: TextStyle(
            fontSize: 40,
            fontWeight: FontWeight.w900,
            color: PhColors.blue,
            height: 1.0,
          ),
          titleLarge: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
          bodyMedium: TextStyle(
            fontSize: 14,
            color: PhColors.greyText,
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            elevation: 0,
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
        ),
      );
}
