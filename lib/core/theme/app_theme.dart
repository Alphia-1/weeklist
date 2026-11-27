import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_palette.dart';

/// 全局主题构建器
class AppTheme {
  AppTheme._();

  static ThemeData build({
    required Accent accent,
    required Brightness brightness,
    required double fontScale,
  }) {
    final isDark = brightness == Brightness.dark;
    final primary = AppPalette.liftFor(accent.primary, brightness);

    final bg = isDark ? AppPalette.darkBg : AppPalette.lightBg;
    final surface = isDark ? AppPalette.darkSurface : AppPalette.lightSurface;
    final ink = isDark ? AppPalette.darkInk : AppPalette.lightInk;
    final inkSoft = isDark ? AppPalette.darkInkSoft : AppPalette.lightInkSoft;
    final line = isDark ? AppPalette.darkLine : AppPalette.lightLine;

    final scheme = ColorScheme(
      brightness: brightness,
      primary: primary,
      onPrimary: isDark ? const Color(0xFF221510) : Colors.white,
      primaryContainer: isDark
          ? Color.lerp(primary, AppPalette.darkSurface, 0.78)!
          : accent.soft,
      onPrimaryContainer: primary,
      secondary: primary,
      onSecondary: isDark ? const Color(0xFF221510) : Colors.white,
      secondaryContainer: isDark
          ? Color.lerp(primary, AppPalette.darkSurface, 0.82)!
          : accent.soft,
      onSecondaryContainer: primary,
      error: const Color(0xFFE4695A),
      onError: Colors.white,
      surface: surface,
      onSurface: ink,
      onSurfaceVariant: inkSoft,
      outline: line,
      outlineVariant: line,
      inverseSurface: ink,
      onInverseSurface: bg,
    );

    // 中文优先字体栈：系统字体即可，避免打包体积与加载闪烁
    const fontFamilyFallback = <String>[
      'Noto Sans CJK SC',
      'Source Han Sans SC',
      'PingFang SC',
      'Microsoft YaHei',
      'sans-serif',
    ];

    TextStyle t(double size, FontWeight w, {Color? c, double? h, double? ls}) {
      return TextStyle(
        fontSize: size * fontScale,
        fontWeight: w,
        color: c ?? ink,
        height: h ?? 1.35,
        letterSpacing: ls ?? 0,
        fontFamilyFallback: fontFamilyFallback,
        fontFeatures: const [FontFeature.tabularFigures()],
      );
    }

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: bg,
      canvasColor: bg,
      splashFactory: InkSparkle.splashFactory,
      fontFamilyFallback: fontFamilyFallback,
      textTheme: TextTheme(
        displayLarge: t(34, FontWeight.w700, h: 1.1, ls: -0.8),
        displayMedium: t(28, FontWeight.w700, h: 1.1, ls: -0.6),
        headlineMedium: t(22, FontWeight.w700, h: 1.2, ls: -0.3),
        titleLarge: t(18, FontWeight.w600, h: 1.3),
        titleMedium: t(16, FontWeight.w600, h: 1.3),
        bodyLarge: t(15.5, FontWeight.w400),
        bodyMedium: t(14, FontWeight.w400),
        bodySmall: t(12.5, FontWeight.w400, c: inkSoft),
        labelLarge: t(14, FontWeight.w600),
        labelSmall: t(11, FontWeight.w600, c: inkSoft, ls: 0.4),
      ),
      iconTheme: IconThemeData(color: ink, size: 22),
      dividerTheme: DividerThemeData(color: line, thickness: 1, space: 1),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isDark ? const Color(0xFF2E2723) : const Color(0xFF2B2420),
        contentTextStyle: TextStyle(
          color: const Color(0xFFF7F1EA),
          fontSize: 14 * fontScale,
          fontFamilyFallback: fontFamilyFallback,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      ),
    );
  }
}
