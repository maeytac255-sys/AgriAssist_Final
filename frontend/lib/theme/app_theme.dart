import 'package:flutter/material.dart';

class AppColors {
  static const forest = Color(0xFF12382A);
  static const forestDeep = Color(0xFF0C2A20);
  static const primary = Color(0xFF1F7A4C);
  static const primaryDark = Color(0xFF16633C);
  static const mint = Color(0xFFE7F4EC);
  static const mintSoft = Color(0xFFF3F8F5);
  static const sidebar = Color(0xFFECF6F0);
  static const activeNav = Color(0xFFCDE8D7);
  static const card = Colors.white;
  static const text = Color(0xFF163028);
  static const muted = Color(0xFF5B7267);
  static const danger = Color(0xFFC62828);
  static const warning = Color(0xFFE65100);
  static const info = Color(0xFF2E7D32);
}

class AppTheme {
  static ThemeData light() {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        primary: AppColors.primary,
        surface: AppColors.mintSoft,
      ),
      scaffoldBackgroundColor: AppColors.mintSoft,
      fontFamily: 'Segoe UI',
    );
    return base.copyWith(
      textTheme: base.textTheme.apply(
        bodyColor: AppColors.text,
        displayColor: AppColors.text,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFFF7FAF8),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFD7E4DC)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFD7E4DC)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.4),
        ),
      ),
    );
  }
}
