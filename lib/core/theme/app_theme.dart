import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';

/// 脊线 · 设计变量
/// 取自「清新自然」方向：浅苔底色、白卡片、森林绿主色，赭金只做图形点缀。
abstract final class AppColors {
  static const bg = Color(0xFFF3F7F2);
  static const bgDeep = Color(0xFFEAF1E8);
  static const surface = Color(0xFFFFFFFF);
  static const surfaceSoft = Color(0xFFF8FAF6);
  static const ink = Color(0xFF1F2A22);
  static const inkSoft = Color(0xFF34443A);
  static const muted = Color(0xFF56665A);
  static const mutedLight = Color(0xFF7A8A7D);
  static const line = Color(0xFFDCE6DA);
  static const lineStrong = Color(0xFFC6D4C4);
  static const primary = Color(0xFF2F7D4F);
  static const primaryDeep = Color(0xFF1E5B38);
  static const primaryDark = Color(0xFF143D28);
  static const primarySoft = Color(0xFFE3EFE4);
  static const accent = Color(0xFFC9962A);
  static const accentSoft = Color(0xFFF5EACD);
  static const good = Color(0xFF2F7D4F);
  static const warn = Color(0xFFC1872E);
  static const bad = Color(0xFFB96045);
  static const badSoft = Color(0xFFF4E4DE);
  static const cream = Color(0xFFF7F4EA);
  static const white = Color(0xFFFFFFFF);
  static const shadow = Color(0x14203D2B);
}

abstract final class AppRadius {
  static const sm = 10.0;
  static const md = 14.0;
  static const lg = 20.0;
  static const xl = 28.0;
  static const pill = 999.0;
}

abstract final class AppSpacing {
  static const x1 = 4.0;
  static const x2 = 8.0;
  static const x3 = 12.0;
  static const x4 = 16.0;
  static const x5 = 20.0;
  static const x6 = 24.0;
  static const x7 = 32.0;
  static const x8 = 40.0;
  static const x9 = 48.0;
}

abstract final class AppFonts {
  /// 中文优先 MiSans / OPPOSans（如设备已安装），否则走系统中文无衬线。
  static const family = 'MiSans';
  static const fallback = <String>[
    'OPPOSans',
    'HarmonyOS Sans SC',
    'Noto Sans SC',
    'PingFang SC',
    'Microsoft YaHei',
  ];
}

ThemeData buildAppTheme() {
  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    scaffoldBackgroundColor: AppColors.bg,
    fontFamily: AppFonts.family,
    fontFamilyFallback: AppFonts.fallback,
    colorScheme: const ColorScheme.light(
      primary: AppColors.primary,
      onPrimary: AppColors.white,
      primaryContainer: AppColors.primarySoft,
      onPrimaryContainer: AppColors.primaryDark,
      secondary: AppColors.accent,
      onSecondary: AppColors.ink,
      surface: AppColors.surface,
      onSurface: AppColors.ink,
      outline: AppColors.line,
      error: AppColors.bad,
    ),
  );

  final text = base.textTheme
      .apply(
        bodyColor: AppColors.ink,
        displayColor: AppColors.ink,
        fontFamily: AppFonts.family,
        fontFamilyFallback: AppFonts.fallback,
      )
      .copyWith(
        displayLarge: const TextStyle(
          fontSize: 56,
          height: 1.02,
          fontWeight: FontWeight.w600,
          letterSpacing: -1.8,
          color: AppColors.ink,
        ),
        displayMedium: const TextStyle(
          fontSize: 44,
          height: 1.05,
          fontWeight: FontWeight.w600,
          letterSpacing: -1.2,
          color: AppColors.ink,
        ),
        headlineLarge: const TextStyle(
          fontSize: 32,
          height: 1.16,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.7,
          color: AppColors.ink,
        ),
        headlineMedium: const TextStyle(
          fontSize: 26,
          height: 1.2,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.4,
          color: AppColors.ink,
        ),
        titleLarge: const TextStyle(
          fontSize: 20,
          height: 1.25,
          fontWeight: FontWeight.w600,
          color: AppColors.ink,
        ),
        titleMedium: const TextStyle(
          fontSize: 16,
          height: 1.35,
          fontWeight: FontWeight.w600,
          color: AppColors.ink,
        ),
        bodyLarge: const TextStyle(
          fontSize: 16,
          height: 1.6,
          fontWeight: FontWeight.w400,
          color: AppColors.ink,
        ),
        bodyMedium: const TextStyle(
          fontSize: 14,
          height: 1.6,
          fontWeight: FontWeight.w400,
          color: AppColors.inkSoft,
        ),
        bodySmall: const TextStyle(
          fontSize: 12,
          height: 1.5,
          fontWeight: FontWeight.w400,
          color: AppColors.muted,
        ),
        labelLarge: const TextStyle(
          fontSize: 14,
          height: 1.2,
          fontWeight: FontWeight.w600,
          color: AppColors.ink,
        ),
        labelMedium: const TextStyle(
          fontSize: 12,
          height: 1.2,
          fontWeight: FontWeight.w500,
          color: AppColors.muted,
        ),
      );

  return base.copyWith(
    textTheme: text,
    splashFactory: InkSparkle.splashFactory,
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: CupertinoPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      },
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      centerTitle: false,
      foregroundColor: AppColors.ink,
      titleTextStyle: TextStyle(
        fontFamily: AppFonts.family,
        fontFamilyFallback: AppFonts.fallback,
        fontSize: 18,
        fontWeight: FontWeight.w600,
        color: AppColors.ink,
      ),
    ),
    dividerTheme: const DividerThemeData(
      color: AppColors.line,
      thickness: 1,
      space: 1,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.primaryDark,
        foregroundColor: AppColors.white,
        minimumSize: const Size(0, 52),
        padding: const EdgeInsets.symmetric(horizontal: 24),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        textStyle: const TextStyle(
          fontFamily: AppFonts.family,
          fontSize: 15,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.2,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.ink,
        minimumSize: const Size(0, 48),
        side: const BorderSide(color: AppColors.lineStrong),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        textStyle: const TextStyle(
          fontFamily: AppFonts.family,
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (state) => state.contains(WidgetState.selected)
            ? AppColors.white
            : AppColors.white,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (state) => state.contains(WidgetState.selected)
            ? AppColors.primary
            : AppColors.lineStrong,
      ),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
    sliderTheme: SliderThemeData(
      activeTrackColor: AppColors.primary,
      inactiveTrackColor: AppColors.line,
      thumbColor: AppColors.primaryDark,
      overlayColor: AppColors.primary.withValues(alpha: 0.10),
      trackHeight: 3,
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: AppColors.ink,
      contentTextStyle: const TextStyle(
        color: AppColors.white,
        fontFamily: AppFonts.family,
        fontSize: 13,
      ),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
    ),
  );
}

BoxDecoration softCardDecoration({
  Color color = AppColors.surface,
  double radius = AppRadius.lg,
  bool border = true,
  bool shadow = true,
}) {
  return BoxDecoration(
    color: color,
    borderRadius: BorderRadius.circular(radius),
    border: border
        ? Border.all(color: AppColors.line.withValues(alpha: 0.9))
        : null,
    boxShadow: shadow
        ? const [
            BoxShadow(
              color: AppColors.shadow,
              blurRadius: 24,
              offset: Offset(0, 8),
            ),
          ]
        : null,
  );
}

TextStyle editorialLabel({Color color = AppColors.muted}) => TextStyle(
  fontSize: 11,
  height: 1.2,
  fontWeight: FontWeight.w600,
  letterSpacing: 1.6,
  color: color,
);
