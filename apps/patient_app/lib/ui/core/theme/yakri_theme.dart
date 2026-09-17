import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:yakri_patient/ui/core/theme/yakri_colors.dart';

abstract final class YakriTheme {
  static ThemeData get light {
    final scheme = ColorScheme.fromSeed(
      seedColor: YakriColors.teal,
      brightness: Brightness.light,
      primary: YakriColors.inkNavy,
      secondary: YakriColors.teal,
      surface: YakriColors.surface,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: YakriColors.canvas,
      appBarTheme: const AppBarTheme(
        backgroundColor: YakriColors.canvas,
        foregroundColor: YakriColors.inkNavy,
        elevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle.dark,
      ),
      cardTheme: const CardThemeData(
        color: YakriColors.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(20)),
          side: BorderSide(color: YakriColors.border),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(56),
          backgroundColor: YakriColors.inkNavy,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}
