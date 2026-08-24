import 'package:flutter/material.dart';
import 'package:krishi_sech/app/theme/app_colors.dart';
import 'package:krishi_sech/app/theme/app_motion.dart';

abstract final class AppTheme {
  static ThemeData get light {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.seed,
      brightness: Brightness.light,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.lightBackground,
      fontFamily: 'Roboto',
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: colorScheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: colorScheme.outlineVariant),
        ),
      ),
      cardTheme: const CardThemeData(
        color: Colors.white,
        elevation: 0,
        margin: EdgeInsets.zero,
      ),
      filledButtonTheme: const FilledButtonThemeData(
        style: ButtonStyle(animationDuration: AppMotion.fast),
      ),
      elevatedButtonTheme: const ElevatedButtonThemeData(
        style: ButtonStyle(animationDuration: AppMotion.fast),
      ),
      outlinedButtonTheme: const OutlinedButtonThemeData(
        style: ButtonStyle(animationDuration: AppMotion.fast),
      ),
      textButtonTheme: const TextButtonThemeData(
        style: ButtonStyle(animationDuration: AppMotion.fast),
      ),
      appBarTheme: AppBarTheme(
        centerTitle: false,
        backgroundColor: colorScheme.surface,
        foregroundColor: colorScheme.onSurface,
      ),
    );
  }

  static ThemeData get dark {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.seed,
      brightness: Brightness.dark,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.darkBackground,
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
      ),
      appBarTheme: AppBarTheme(
        centerTitle: false,
        backgroundColor: colorScheme.surface,
        foregroundColor: colorScheme.onSurface,
      ),
      filledButtonTheme: const FilledButtonThemeData(
        style: ButtonStyle(animationDuration: AppMotion.fast),
      ),
      elevatedButtonTheme: const ElevatedButtonThemeData(
        style: ButtonStyle(animationDuration: AppMotion.fast),
      ),
      outlinedButtonTheme: const OutlinedButtonThemeData(
        style: ButtonStyle(animationDuration: AppMotion.fast),
      ),
      textButtonTheme: const TextButtonThemeData(
        style: ButtonStyle(animationDuration: AppMotion.fast),
      ),
    );
  }
}
