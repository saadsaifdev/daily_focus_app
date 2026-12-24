import 'package:flutter/material.dart';

abstract final class AppTheme {
  static const background = Color(0xFF111319),
      surface = background,
      surfaceLowest = Color(0xFF0C0E14),
      surfaceLow = Color(0xFF191B22),
      surfaceContainer = Color(0xFF1E1F26),
      surfaceHigh = Color(0xFF282A30),
      surfaceHighest = Color(0xFF33343B),
      primary = Color(0xFFC0C1FF),
      primaryContainer = Color(0xFF8083FF),
      onPrimaryContainer = Color(0xFF0D0096),
      secondary = Color(0xFF4EDEA3),
      secondaryContainer = Color(0xFF00A572),
      onSecondary = Color(0xFF003824),
      tertiary = Color(0xFFFFB0CD),
      error = Color(0xFFFFB4AB),
      errorContainer = Color(0xFF93000A),
      onErrorContainer = Color(0xFFFFDAD6),
      onSurface = Color(0xFFE2E2EB),
      onSurfaceVariant = Color(0xFFC7C4D7),
      outline = Color(0xFF908FA0),
      outlineVariant = Color(0xFF464554);
  static final dark = ThemeData.dark().copyWith(
    scaffoldBackgroundColor: background,
    colorScheme: const ColorScheme.dark(
      surface: surface,
      primary: primary,
      primaryContainer: primaryContainer,
      onPrimaryContainer: onPrimaryContainer,
      secondary: secondary,
      secondaryContainer: secondaryContainer,
      onSecondary: onSecondary,
      tertiary: tertiary,
      error: error,
      errorContainer: errorContainer,
      onErrorContainer: onErrorContainer,
      onSurface: onSurface,
      onSurfaceVariant: onSurfaceVariant,
      outline: outline,
      outlineVariant: outlineVariant,
    ),
    textTheme: ThemeData.dark().textTheme.copyWith(
      headlineLarge: const TextStyle(
        fontSize: 24,
        fontWeight: FontWeight.w600,
        height: 32 / 24,
        letterSpacing: -.48,
        color: onSurface,
      ),
      headlineSmall: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        height: 24 / 18,
        letterSpacing: -.18,
        color: onSurface,
      ),
      bodyLarge: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w400,
        height: 24 / 16,
        color: onSurface,
      ),
      bodyMedium: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        height: 20 / 14,
        color: onSurface,
      ),
      bodySmall: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        height: 16 / 12,
        letterSpacing: .12,
        color: onSurface,
      ),
      labelMedium: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        height: 20 / 14,
        letterSpacing: .14,
        color: onSurface,
      ),
      labelSmall: const TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        height: 14 / 11,
        letterSpacing: .44,
        color: onSurface,
      ),
    ),
    datePickerTheme: const DatePickerThemeData(
      backgroundColor: surfaceLow,
      headerBackgroundColor: surfaceContainer,
      headerForegroundColor: onSurface,
    ),
    timePickerTheme: TimePickerThemeData(
      backgroundColor: surfaceLow,
      dialBackgroundColor: surfaceContainer,
      hourMinuteColor: WidgetStateColor.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? primaryContainer
            : surfaceContainer,
      ),
      hourMinuteTextColor: WidgetStateColor.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? onPrimaryContainer
            : onSurfaceVariant,
      ),
      dayPeriodColor: WidgetStateColor.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? primaryContainer
            : surfaceContainer,
      ),
      dayPeriodTextColor: WidgetStateColor.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? onPrimaryContainer
            : onSurfaceVariant,
      ),
      dialHandColor: primaryContainer,
      dialTextColor: WidgetStateColor.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? onPrimaryContainer
            : onSurface,
      ),
      entryModeIconColor: primary,
    ),
    bottomSheetTheme: const BottomSheetThemeData(backgroundColor: surfaceLow),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: surfaceContainer,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: outlineVariant.withValues(alpha: .4)),
      ),
      actionTextColor: primary,
      contentTextStyle: const TextStyle(color: onSurface, fontSize: 14),
    ),
  );
}
