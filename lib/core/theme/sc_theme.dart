import 'package:flutter/material.dart';

import 'sc_colors.dart';

/// Dark-only theme for v2.0. Yellow is a fill colour; text on yellow is black.
class ScTheme {
  const ScTheme._();

  static ThemeData get dark {
    const scheme = ColorScheme.dark(
      primary: ScColors.yellow,
      onPrimary: Colors.black,
      secondary: ScColors.yellowLight,
      onSecondary: Colors.black,
      surface: ScColors.card,
      onSurface: ScColors.text,
      error: ScColors.error,
      onError: Colors.black,
      outline: ScColors.border,
    );
    final base = ThemeData(useMaterial3: true, colorScheme: scheme, brightness: Brightness.dark);
    final rounded12 = RoundedRectangleBorder(borderRadius: BorderRadius.circular(12));
    OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: c, width: w),
        );
    return base.copyWith(
      scaffoldBackgroundColor: ScColors.canvas,
      textTheme: base.textTheme.apply(fontFamily: 'Inter', bodyColor: ScColors.text, displayColor: ScColors.text),
      appBarTheme: const AppBarTheme(
        backgroundColor: ScColors.canvas,
        foregroundColor: ScColors.text,
        elevation: 0,
        centerTitle: false,
      ),
      cardTheme: const CardThemeData(
        color: ScColors.card,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(14)),
          side: BorderSide(color: ScColors.border),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: ScColors.screen,
        indicatorColor: ScColors.yellow,
        iconTheme: WidgetStateProperty.resolveWith(
          (s) => IconThemeData(color: s.contains(WidgetState.selected) ? Colors.black : ScColors.textSecondary),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (s) => TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: s.contains(WidgetState.selected) ? ScColors.yellow : ScColors.textSecondary,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: ScColors.yellow,
          foregroundColor: Colors.black,
          disabledBackgroundColor: ScColors.yellow.withValues(alpha: 0.35),
          disabledForegroundColor: Colors.black54,
          minimumSize: const Size.fromHeight(48),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
          shape: rounded12,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: ScColors.text,
          side: const BorderSide(color: ScColors.border),
          minimumSize: const Size.fromHeight(48),
          shape: rounded12,
        ),
      ),
      textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(foregroundColor: ScColors.yellow)),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: ScColors.yellow,
        foregroundColor: Colors.black,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: ScColors.screen,
        labelStyle: const TextStyle(color: ScColors.textSecondary),
        border: border(ScColors.border),
        enabledBorder: border(ScColors.border),
        focusedBorder: border(ScColors.yellow, 1.5),
        errorBorder: border(ScColors.error),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? ScColors.yellow : Colors.transparent,
        ),
        checkColor: const WidgetStatePropertyAll(Colors.black),
      ),
      dialogTheme: const DialogThemeData(backgroundColor: ScColors.card),
      dividerColor: ScColors.border,
    );
  }
}
