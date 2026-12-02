import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';

/// 脊线 · 设计变量
/// 深色优先：深炭底、低眩光表面、柔和语义色；视频始终是主视觉。
abstract final class AppColors {
  static const bg = Color(0xFF0F1115);
  static const bgDeep = Color(0xFF0B0D11);
  static const surface = Color(0xFF171A21);
  static const surfaceSoft = Color(0xFF1F242E);
  static const ink = Color(0xFFECEFF4);
  static const inkSoft = Color(0xFFC8D0DC);
  static const muted = Color(0xFF9AA3B2);
  static const mutedLight = Color(0xFF667085);
  static const line = Color(0x14FFFFFF);
  static const lineStrong = Color(0xFF2A303B);
  static const primary = Color(0xFF4ADE80);
  static const primaryDeep = Color(0xFF34D399);
  static const primaryDark = Color(0xFF171A21);
  static const primarySoft = Color(0xFF1F242E);
  static const accent = Color(0xFFFBBF24);
  static const accentSoft = Color(0xFF3A2E1A);
  static const good = Color(0xFF4ADE80);
  static const warn = Color(0xFFFBBF24);
  static const bad = Color(0xFFF87171);
  static const badSoft = Color(0xFF3A1F22);
  static const cream = Color(0xFFECEFF4);
  static const white = Color(0xFFECEFF4);
  static const shadow = Color(0x66000000);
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
  /// F-Droid 兼容：不内置非自由字体，使用系统无衬线（Android 上为 Noto Sans CJK）。
  static const family = 'sans-serif';
  static const fallback = <String>[
    'Noto Sans CJK SC',
    'Noto Sans SC',
    'OPPOSans',
    'HarmonyOS Sans SC',
    'PingFang SC',
    'Microsoft YaHei',
  ];
}

ThemeData buildAppTheme() {
  final scheme =
      ColorScheme.fromSeed(
        seedColor: const Color(0xFF5FAF7A),
        brightness: Brightness.dark,
      ).copyWith(
        primary: const Color(0xFF8BDBAA),
        onPrimary: const Color(0xFF0F1115),
        primaryContainer: const Color(0xFF1D3A2A),
        onPrimaryContainer: const Color(0xFFC8F5D5),
        secondary: const Color(0xFF9DC4FF),
        onSecondary: const Color(0xFF0F1115),
        secondaryContainer: const Color(0xFF243247),
        onSecondaryContainer: const Color(0xFFD8E7FF),
        tertiary: const Color(0xFFF6C96B),
        onTertiary: const Color(0xFF2A210F),
        tertiaryContainer: const Color(0xFF3A2E1A),
        onTertiaryContainer: const Color(0xFFFFE2A6),
        error: const Color(0xFFFFB4AB),
        onError: const Color(0xFF690005),
        errorContainer: const Color(0xFF3A1F22),
        onErrorContainer: const Color(0xFFFFDAD6),
        surface: const Color(0xFF0F1115),
        surfaceContainerLowest: const Color(0xFF0B0D11),
        surfaceContainerLow: const Color(0xFF171A21),
        surfaceContainer: const Color(0xFF1B2028),
        surfaceContainerHigh: const Color(0xFF222832),
        surfaceContainerHighest: const Color(0xFF2A303B),
        onSurface: const Color(0xFFECEFF4),
        onSurfaceVariant: const Color(0xFFAAB4C0),
        outline: const Color(0xFF7A8490),
        outlineVariant: const Color(0xFF3A424D),
      );
  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: scheme,
    scaffoldBackgroundColor: scheme.surface,
    fontFamily: AppFonts.family,
    fontFamilyFallback: AppFonts.fallback,
  );

  final text = base.textTheme
      .apply(
        bodyColor: scheme.onSurface,
        displayColor: scheme.onSurface,
        fontFamily: AppFonts.family,
        fontFamilyFallback: AppFonts.fallback,
      )
      .copyWith(
        displayLarge: TextStyle(
          fontSize: 57,
          height: 1.12,
          fontWeight: FontWeight.w400,
          letterSpacing: -0.25,
          color: scheme.onSurface,
        ),
        displayMedium: TextStyle(
          fontSize: 45,
          height: 1.16,
          fontWeight: FontWeight.w400,
          color: scheme.onSurface,
        ),
        displaySmall: TextStyle(
          fontSize: 36,
          height: 1.22,
          fontWeight: FontWeight.w400,
          color: scheme.onSurface,
        ),
        headlineLarge: TextStyle(
          fontSize: 32,
          height: 1.25,
          fontWeight: FontWeight.w500,
          color: scheme.onSurface,
        ),
        headlineMedium: TextStyle(
          fontSize: 28,
          height: 1.29,
          fontWeight: FontWeight.w500,
          color: scheme.onSurface,
        ),
        headlineSmall: TextStyle(
          fontSize: 24,
          height: 1.33,
          fontWeight: FontWeight.w500,
          color: scheme.onSurface,
        ),
        titleLarge: TextStyle(
          fontSize: 22,
          height: 1.27,
          fontWeight: FontWeight.w500,
          color: scheme.onSurface,
        ),
        titleMedium: TextStyle(
          fontSize: 16,
          height: 1.5,
          fontWeight: FontWeight.w500,
          color: scheme.onSurface,
        ),
        bodyLarge: TextStyle(
          fontSize: 16,
          height: 1.6,
          fontWeight: FontWeight.w400,
          color: scheme.onSurface,
        ),
        bodyMedium: TextStyle(
          fontSize: 14,
          height: 1.57,
          fontWeight: FontWeight.w400,
          color: scheme.onSurface,
        ),
        bodySmall: TextStyle(
          fontSize: 12,
          height: 1.5,
          fontWeight: FontWeight.w400,
          color: scheme.onSurfaceVariant,
        ),
        labelLarge: TextStyle(
          fontSize: 14,
          height: 1.43,
          fontWeight: FontWeight.w500,
          color: scheme.onSurface,
        ),
        labelMedium: TextStyle(
          fontSize: 12,
          height: 1.33,
          fontWeight: FontWeight.w500,
          color: scheme.onSurfaceVariant,
        ),
      );

  return base.copyWith(
    textTheme: text,
    splashFactory: InkSparkle.splashFactory,
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      },
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      centerTitle: false,
      foregroundColor: scheme.onSurface,
      titleTextStyle: TextStyle(
        fontFamily: AppFonts.family,
        fontFamilyFallback: AppFonts.fallback,
        fontSize: 22,
        fontWeight: FontWeight.w400,
        color: scheme.onSurface,
      ),
    ),
    dividerTheme: DividerThemeData(
      color: scheme.outlineVariant,
      thickness: 1,
      space: 1,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        minimumSize: const Size(0, 52),
        padding: const EdgeInsets.symmetric(horizontal: 24),
        shape: const StadiumBorder(),
        textStyle: const TextStyle(
          fontFamily: AppFonts.family,
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: scheme.onSurface,
        minimumSize: const Size(0, 48),
        side: BorderSide(color: scheme.outline),
        shape: const StadiumBorder(),
        textStyle: const TextStyle(
          fontFamily: AppFonts.family,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: scheme.secondary,
        minimumSize: const Size(48, 48),
        shape: const StadiumBorder(),
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (state) => state.contains(WidgetState.selected)
            ? scheme.onPrimary
            : scheme.onSurfaceVariant,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (state) => state.contains(WidgetState.selected)
            ? scheme.primary
            : scheme.surfaceContainerHighest,
      ),
      trackOutlineColor: WidgetStatePropertyAll(scheme.outlineVariant),
    ),
    sliderTheme: SliderThemeData(
      activeTrackColor: scheme.primary,
      inactiveTrackColor: scheme.surfaceContainerHighest,
      thumbColor: scheme.primary,
      overlayColor: scheme.primary.withValues(alpha: 0.12),
      trackHeight: 3,
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: scheme.surfaceContainerHighest,
      contentTextStyle: TextStyle(
        color: scheme.onSurface,
        fontFamily: AppFonts.family,
        fontSize: 14,
      ),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: scheme.surfaceContainer,
      indicatorColor: scheme.secondaryContainer,
      elevation: 0,
      height: 80,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontFamily: AppFonts.family,
          fontSize: 12,
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w600
              : FontWeight.w500,
          color: states.contains(WidgetState.selected)
              ? scheme.onSecondaryContainer
              : scheme.onSurfaceVariant,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected)
              ? scheme.onSecondaryContainer
              : scheme.onSurfaceVariant,
        ),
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
