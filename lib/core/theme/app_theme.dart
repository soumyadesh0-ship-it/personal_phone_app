import 'package:material_ui/material_ui.dart';

import 'app_palette.dart';

/// Complete, independently crafted Light and Dark Material 3 themes for
/// Personal Phone App.
class AppTheme {
  AppTheme._();

  static ThemeData get lightTheme => _build(
        brightness: Brightness.light,
        palette: AppColors.light,
      );

  static ThemeData get darkTheme => _build(
        brightness: Brightness.dark,
        palette: AppColors.dark,
      );

  static ThemeData _build({
    required Brightness brightness,
    required AppColors palette,
  }) {
    final isLight = brightness == Brightness.light;

    final scheme = ColorScheme(
      brightness: brightness,
      primary: isLight ? AppPalette.charcoal : AppPalette.lime,
      onPrimary: isLight ? AppPalette.cream : AppPalette.charcoal,
      primaryContainer: isLight ? AppPalette.lime : const Color(0xFF3A4B1B),
      onPrimaryContainer: isLight ? AppPalette.charcoal : AppPalette.lime,
      secondary: AppPalette.lavender,
      onSecondary: isLight ? AppPalette.charcoal : AppPalette.charcoal,
      secondaryContainer:
          isLight ? AppPalette.softTint(AppPalette.lavender, brightness) : const Color(0xFF3D2E52),
      onSecondaryContainer: isLight ? AppPalette.charcoal : const Color(0xFFEBD9FF),
      tertiary: AppPalette.pink,
      onTertiary: AppPalette.charcoal,
      tertiaryContainer:
          isLight ? AppPalette.softTint(AppPalette.pink, brightness) : const Color(0xFF4F2B41),
      onTertiaryContainer: isLight ? AppPalette.charcoal : const Color(0xFFFFD8EE),
      error: AppPalette.coral,
      onError: AppPalette.charcoal,
      errorContainer:
          isLight ? const Color(0xFFFFE4E1) : const Color(0xFF522825),
      onErrorContainer: isLight ? const Color(0xFF5F1811) : const Color(0xFFFFD2CC),
      surface: palette.canvas,
      onSurface: palette.ink,
      onSurfaceVariant: palette.inkMuted,
      surfaceContainerLowest: palette.card,
      surfaceContainerLow: palette.card,
      surfaceContainer: palette.cardSoft,
      surfaceContainerHigh: isLight ? const Color(0xFFEEE6DA) : const Color(0xFF373444),
      surfaceContainerHighest: isLight ? const Color(0xFFE5DCCE) : const Color(0xFF413E4F),
      outline: palette.border,
      outlineVariant: palette.border,
      shadow: palette.shadow,
      scrim: Colors.black54,
      inverseSurface: isLight ? AppPalette.charcoal : AppPalette.cream,
      onInverseSurface: isLight ? AppPalette.cream : AppPalette.charcoal,
      inversePrimary: AppPalette.lime,
    );

    final baseText = TextTheme(
      displaySmall: TextStyle(
        fontSize: 32,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.9,
        height: 1.1,
        color: palette.ink,
      ),
      headlineMedium: TextStyle(
        fontSize: 26,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.7,
        height: 1.15,
        color: palette.ink,
      ),
      headlineSmall: TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.4,
        height: 1.2,
        color: palette.ink,
      ),
      titleLarge: TextStyle(
        fontSize: 19,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
        color: palette.ink,
      ),
      titleMedium: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.1,
        color: palette.ink,
      ),
      titleSmall: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w700,
        color: palette.ink,
      ),
      bodyLarge: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w500,
        height: 1.5,
        color: palette.ink,
      ),
      bodyMedium: TextStyle(
        fontSize: 14.5,
        fontWeight: FontWeight.w500,
        height: 1.45,
        color: palette.ink,
      ),
      bodySmall: TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w500,
        height: 1.4,
        color: palette.inkMuted,
      ),
      labelLarge: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.0,
        color: palette.ink,
      ),
      labelMedium: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.1,
        color: palette.inkMuted,
      ),
      labelSmall: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.2,
        color: palette.inkMuted,
      ),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: palette.canvas,
      textTheme: baseText,
      extensions: [palette],
      splashFactory: InkSparkle.splashFactory,
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: palette.canvas,
        foregroundColor: palette.ink,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: baseText.headlineSmall,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: palette.card,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: palette.border, width: 1.2),
        ),
        margin: EdgeInsets.zero,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: palette.card,
        hintStyle: baseText.bodyMedium?.copyWith(color: palette.inkMuted),
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: BorderSide(color: palette.border, width: 1.4),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: BorderSide(color: palette.border, width: 1.4),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: BorderSide(
            color: isLight ? AppPalette.charcoal : AppPalette.lime,
            width: 2,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(54),
          backgroundColor: isLight ? AppPalette.charcoal : AppPalette.lime,
          foregroundColor: isLight ? AppPalette.cream : AppPalette.charcoal,
          disabledBackgroundColor: palette.cardSoft,
          disabledForegroundColor: palette.inkMuted,
          elevation: 0,
          textStyle: const TextStyle(
            fontSize: 15.5,
            fontWeight: FontWeight.w700,
          ),
          shape: const StadiumBorder(),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: palette.ink,
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
          shape: const StadiumBorder(),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: palette.ink,
          minimumSize: const Size(44, 44),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppPalette.charcoal;
          }
          return isLight ? AppPalette.lightInkMuted : palette.inkMuted;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppPalette.lime;
          }
          return palette.cardSoft;
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return Colors.transparent;
          }
          return palette.border;
        }),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: palette.card,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(28),
          side: BorderSide(color: palette.border, width: 1.2),
        ),
        titleTextStyle: baseText.titleLarge,
        contentTextStyle: baseText.bodyMedium?.copyWith(color: palette.inkMuted),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isLight ? AppPalette.charcoal : AppPalette.lime,
        contentTextStyle: TextStyle(
          color: isLight ? AppPalette.cream : AppPalette.charcoal,
          fontWeight: FontWeight.w600,
          fontSize: 14,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: palette.border,
        thickness: 1.2,
        space: 1,
      ),
    );
  }
}
