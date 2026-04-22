import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

abstract class AppTheme {
  // ─── Brand Colors ────────────────────────────────────────────────────────
  static const primary = Color(0xFF0A84FF);
  static const primaryDark = Color(0xFF0066CC);
  static const accent = Color(0xFF30D158);
  static const error = Color(0xFFFF453A);

  // ─── Light surface colors ─────────────────────────────────────────────────
  static const _bgLight = Color(0xFFF2F2F7);
  static const _surfaceLight = Color(0xFFFFFFFF);
  static const _bubbleInLight = Color(0xFFE9E9EB);

  // ─── Dark surface colors ──────────────────────────────────────────────────
  static const _bgDark = Color(0xFF000000);
  static const _surfaceDark = Color(0xFF1C1C1E);
  static const _bubbleInDark = Color(0xFF2C2C2E);

  // Exposed so pages can use them directly
  static Color bubbleIn(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? _bubbleInDark
      : _bubbleInLight;

  static Color background(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? _bgDark : _bgLight;

  // ─── Shared input decoration ──────────────────────────────────────────────
  static InputDecorationTheme _inputTheme(Color fill) => InputDecorationTheme(
    filled: true,
    fillColor: fill,
    contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide.none,
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide.none,
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: primary, width: 1.8),
    ),
    errorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: error, width: 1.4),
    ),
    focusedErrorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: error, width: 1.8),
    ),
    labelStyle: const TextStyle(fontSize: 14),
    floatingLabelStyle: const TextStyle(
      color: primary,
      fontWeight: FontWeight.w500,
    ),
  );

  static ElevatedButtonThemeData get _buttonTheme => ElevatedButtonThemeData(
    style: ElevatedButton.styleFrom(
      minimumSize: const Size.fromHeight(54),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      elevation: 0,
      textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
    ),
  );

  // ─── Light Theme ──────────────────────────────────────────────────────────
  static final light = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    colorScheme: ColorScheme.fromSeed(
      seedColor: primary,
      brightness: Brightness.light,
      surface: _surfaceLight,
      error: error,
    ),
    scaffoldBackgroundColor: _bgLight,
    appBarTheme: const AppBarTheme(
      elevation: 0,
      scrolledUnderElevation: 0.5,
      centerTitle: false,
      backgroundColor: _surfaceLight,
      foregroundColor: Color(0xFF1C1C1E),
      systemOverlayStyle: SystemUiOverlayStyle(
        statusBarBrightness: Brightness.light,
        statusBarIconBrightness: Brightness.dark,
        systemNavigationBarColor: _surfaceLight,
      ),
      titleTextStyle: TextStyle(
        color: Color(0xFF1C1C1E),
        fontSize: 17,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.3,
      ),
    ),
    inputDecorationTheme: _inputTheme(const Color(0xFFEFEFF4)),
    elevatedButtonTheme: _buttonTheme,
    dividerTheme: const DividerThemeData(space: 0, thickness: 0.5),
    listTileTheme: const ListTileThemeData(
      contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: _surfaceLight,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      margin: EdgeInsets.zero,
    ),
    textTheme: const TextTheme(
      headlineLarge: TextStyle(
        fontSize: 32,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.5,
      ),
      headlineMedium: TextStyle(
        fontSize: 26,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.4,
      ),
      headlineSmall: TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.3,
      ),
      titleLarge: TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.2,
      ),
      titleMedium: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w500,
        letterSpacing: -0.1,
      ),
      bodyLarge: TextStyle(fontSize: 16, letterSpacing: -0.1),
      bodyMedium: TextStyle(fontSize: 14),
      bodySmall: TextStyle(fontSize: 12, color: Color(0xFF8E8E93)),
      labelSmall: TextStyle(fontSize: 11, color: Color(0xFF8E8E93)),
    ),
  );

  // ─── Dark Theme ───────────────────────────────────────────────────────────
  static final dark = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: ColorScheme.fromSeed(
      seedColor: primary,
      brightness: Brightness.dark,
      surface: _surfaceDark,
      error: error,
    ),
    scaffoldBackgroundColor: _bgDark,
    appBarTheme: const AppBarTheme(
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      backgroundColor: _surfaceDark,
      foregroundColor: Colors.white,
      systemOverlayStyle: SystemUiOverlayStyle(
        statusBarBrightness: Brightness.dark,
        statusBarIconBrightness: Brightness.light,
        systemNavigationBarColor: _surfaceDark,
      ),
      titleTextStyle: TextStyle(
        color: Colors.white,
        fontSize: 17,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.3,
      ),
    ),
    inputDecorationTheme: _inputTheme(const Color(0xFF2C2C2E)),
    elevatedButtonTheme: _buttonTheme,
    dividerTheme: const DividerThemeData(
      space: 0,
      thickness: 0.5,
      color: Color(0xFF38383A),
    ),
    listTileTheme: const ListTileThemeData(
      contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: _surfaceDark,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      margin: EdgeInsets.zero,
    ),
    textTheme: const TextTheme(
      headlineLarge: TextStyle(
        fontSize: 32,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.5,
        color: Colors.white,
      ),
      headlineMedium: TextStyle(
        fontSize: 26,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.4,
        color: Colors.white,
      ),
      headlineSmall: TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.3,
        color: Colors.white,
      ),
      titleLarge: TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.2,
        color: Colors.white,
      ),
      titleMedium: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w500,
        letterSpacing: -0.1,
        color: Colors.white,
      ),
      bodyLarge: TextStyle(
        fontSize: 16,
        letterSpacing: -0.1,
        color: Colors.white,
      ),
      bodyMedium: TextStyle(fontSize: 14, color: Color(0xFFEBEBF5)),
      bodySmall: TextStyle(fontSize: 12, color: Color(0xFF8E8E93)),
      labelSmall: TextStyle(fontSize: 11, color: Color(0xFF8E8E93)),
    ),
  );
}
