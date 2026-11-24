import 'package:yakri_patient/ui/core/theme/yakri_typography.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:yakri_patient/ui/core/theme/yakri_colors.dart';
import 'package:yakri_patient/ui/core/theme/yakri_palette.dart';
import 'package:yakri_patient/ui/core/theme/yakri_radius.dart';

abstract final class YakriTheme {
  /// 밝은 배경 위에서 읽히도록 상태바 아이콘을 어둡게 둔다.
  static const lightSystemOverlay = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
    statusBarBrightness: Brightness.light,
    systemNavigationBarColor: Color(0xFFF2F4F6),
    systemNavigationBarIconBrightness: Brightness.dark,
  );

  /// 어두운 배경 위에서는 반대로 밝은 아이콘을 쓴다.
  static const darkSystemOverlay = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
    systemNavigationBarColor: Color(0xFF101013),
    systemNavigationBarIconBrightness: Brightness.light,
  );

  static ThemeData get light => _build(Brightness.light, YakriPalette.light, lightSystemOverlay);

  static ThemeData get dark => _build(Brightness.dark, YakriPalette.dark, darkSystemOverlay);

  /// 라이트와 다크가 같은 구조를 쓰도록 한 곳에서 만든다.
  /// 밝기에 따라 달라지는 값은 전부 [palette]에서 온다.
  static ThemeData _build(
    Brightness brightness,
    YakriPalette palette,
    SystemUiOverlayStyle overlay,
  ) {
    final scheme = ColorScheme.fromSeed(
      seedColor: YakriColors.blue,
      brightness: brightness,
      primary: palette.fillStrong,
      onPrimary: palette.onFillStrong,
      secondary: palette.accent,
      surface: palette.surface,
      onSurface: palette.textPrimary,
      error: palette.danger,
    );

    return ThemeData(
      useMaterial3: true,
      pageTransitionsTheme: PageTransitionsTheme(
        builders: {
          for (final platform in TargetPlatform.values)
            platform: const YakriPageTransitionsBuilder(),
        },
      ),
      brightness: brightness,
      // 앱 전체의 제목과 컨트롤을 한 서체로 묶는다.
      fontFamily: YakriTypography.primaryFamily,
      colorScheme: scheme,
      scaffoldBackgroundColor: palette.canvas,
      extensions: [palette],
      textTheme: TextTheme(
        headlineLarge: TextStyle(
          color: palette.textPrimary,
          fontSize: 34,
          fontWeight: YakriTypography.heroWeight,
          height: 1.17,
          letterSpacing: -1.4,
        ),
        headlineMedium: TextStyle(
          color: palette.textPrimary,
          fontSize: 28,
          fontWeight: YakriTypography.titleWeight,
          height: 1.2,
          letterSpacing: -1.0,
        ),
        titleLarge: TextStyle(
          color: palette.textPrimary,
          fontSize: 21,
          fontWeight: YakriTypography.titleWeight,
          height: 1.28,
          letterSpacing: -0.6,
        ),
        titleMedium: TextStyle(
          color: palette.textPrimary,
          fontSize: 17,
          fontWeight: YakriTypography.controlWeight,
          height: 1.35,
        ),
        bodyLarge: TextStyle(
          color: palette.textPrimary,
          fontSize: 16,
          fontWeight: YakriTypography.bodyWeight,
          height: 1.5,
        ),
        bodyMedium: TextStyle(
          color: palette.textSecondary,
          fontSize: 14,
          fontWeight: YakriTypography.bodyWeight,
          height: 1.5,
        ),
        bodySmall: TextStyle(
          color: palette.textSecondary,
          fontSize: 12,
          fontWeight: YakriTypography.bodyWeight,
          height: 1.5,
        ),
        titleSmall: TextStyle(
          color: palette.textPrimary,
          fontSize: 15,
          fontWeight: YakriTypography.controlWeight,
          height: 1.4,
        ),
        labelLarge: TextStyle(
          color: palette.textPrimary,
          fontWeight: YakriTypography.controlWeight,
        ),
        labelMedium: TextStyle(
          color: palette.textSecondary,
          fontWeight: YakriTypography.supportingWeight,
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: palette.canvas,
        foregroundColor: palette.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        systemOverlayStyle: overlay,
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          enableFeedback: false,
          foregroundColor: palette.textPrimary,
          backgroundColor: palette.surface,
          minimumSize: const Size(44, 44),
          shape: const CircleBorder(),
        ),
      ),
      cardTheme: CardThemeData(
        color: palette.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(YakriRadius.card)),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          enableFeedback: false,
          minimumSize: const Size.fromHeight(56),
          backgroundColor: palette.fillStrong,
          foregroundColor: palette.onFillStrong,
          disabledBackgroundColor: palette.surfaceMuted,
          disabledForegroundColor: palette.textSecondary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(YakriRadius.md),
          ),
          // 버튼은 상속 글자 스타일을 덮어쓰므로 서체를 직접 지정해야 Pretendard가 적용된다.
          textStyle: const TextStyle(
            fontFamily: YakriTypography.primaryFamily,
            fontSize: 17,
            fontWeight: YakriTypography.titleWeight,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          enableFeedback: false,
          minimumSize: const Size(0, 52),
          foregroundColor: palette.textPrimary,
          backgroundColor: palette.surfaceMuted,
          side: BorderSide.none,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(YakriRadius.md)),
          textStyle: const TextStyle(
            fontFamily: YakriTypography.primaryFamily,
            fontSize: 15,
            fontWeight: YakriTypography.controlWeight,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(enableFeedback: false, foregroundColor: palette.accent),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: palette.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(YakriRadius.lg)),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: palette.surface,
        modalBackgroundColor: palette.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(YakriRadius.sheet)),
        ),
        showDragHandle: true,
        dragHandleColor: palette.border,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xF0282C34),
        contentTextStyle: const TextStyle(
          color: Colors.white,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(YakriRadius.md)),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: palette.surface,
        selectedColor: palette.band,
        labelStyle: TextStyle(color: palette.textPrimary, fontWeight: FontWeight.w500),
        secondaryLabelStyle: TextStyle(color: palette.onBand, fontWeight: FontWeight.w700),
        side: BorderSide(color: palette.border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(YakriRadius.pill)),
        showCheckmark: false,
      ),
      dividerTheme: DividerThemeData(color: palette.border, thickness: 1, space: 1),
      listTileTheme: ListTileThemeData(
        enableFeedback: false,
        iconColor: palette.accent,
        textColor: palette.textPrimary,
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: palette.surfaceMuted,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 18,
        ),
        labelStyle: TextStyle(
          color: palette.textSecondary,
          fontWeight: FontWeight.w600,
        ),
        hintStyle: TextStyle(color: palette.textSecondary),
        prefixIconColor: palette.textSecondary,
        suffixIconColor: palette.textSecondary,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(YakriRadius.md),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(YakriRadius.md),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(YakriRadius.md),
          borderSide: BorderSide(color: palette.accent, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(YakriRadius.md),
          borderSide: BorderSide(color: palette.danger),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(YakriRadius.md),
          borderSide: BorderSide(color: palette.danger, width: 1.5),
        ),
      ),
    );
  }
}
