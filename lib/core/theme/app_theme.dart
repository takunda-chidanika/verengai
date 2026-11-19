import 'package:flutter/material.dart';

import 'package:verengai/domain/models/enums.dart';
import 'package:verengai/core/theme/app_colors.dart';

/// Builds the three Material 3 themes.
///
/// Each starts from the logo's gold seed and then overrides the surfaces by hand. Seeding alone
/// produces lilac-leaning neutrals from a yellow seed, which fight the warm paper feel the reader
/// is after, so the neutral ramp is specified explicitly.
abstract final class AppTheme {
  static ThemeData of(ReaderThemeMode mode) => switch (mode) {
        ReaderThemeMode.light => _light,
        ReaderThemeMode.dark => _dark,
        ReaderThemeMode.sepia => _sepia,
        // Night darkens the page, not the interface: the bars and sheets around it are the dark
        // ones, so nothing bright sits beside a dimmed page.
        ReaderThemeMode.night => _dark,
      };

  /// The reading theme the app-wide [preference] stands for.
  ///
  /// Shared by the app shell and the reader, so a document left on "App" reads in whatever the
  /// app is set to rather than always light.
  static ReaderThemeMode resolve(AppThemeMode preference, {required bool systemIsDark}) =>
      switch (preference) {
        AppThemeMode.light => ReaderThemeMode.light,
        AppThemeMode.dark => ReaderThemeMode.dark,
        AppThemeMode.sepia => ReaderThemeMode.sepia,
        AppThemeMode.night => ReaderThemeMode.night,
        AppThemeMode.system => systemIsDark ? ReaderThemeMode.dark : ReaderThemeMode.light,
      };

  static final _light = _build(
    brightness: Brightness.light,
    primary: AppColors.lightPrimary,
    onPrimary: AppColors.lightOnPrimary,
    secondary: AppColors.lightSecondary,
    surface: AppColors.lightSurface,
    surfaceContainer: AppColors.lightSurfaceContainer,
    surfaceContainerHigh: AppColors.lightSurfaceContainerHigh,
    onSurface: AppColors.lightOnSurface,
    onSurfaceVariant: AppColors.lightOnSurfaceVariant,
    outline: AppColors.lightOutline,
    error: AppColors.lightError,
  );

  static final _dark = _build(
    brightness: Brightness.dark,
    primary: AppColors.darkPrimary,
    onPrimary: AppColors.darkOnPrimary,
    secondary: AppColors.darkSecondary,
    surface: AppColors.darkSurface,
    surfaceContainer: AppColors.darkSurfaceContainer,
    surfaceContainerHigh: AppColors.darkSurfaceContainerHigh,
    onSurface: AppColors.darkOnSurface,
    onSurfaceVariant: AppColors.darkOnSurfaceVariant,
    outline: AppColors.darkOutline,
    error: AppColors.darkError,
  );

  /// Sepia is a light-brightness scheme: the page is warm paper, the text is ink brown.
  static final _sepia = _build(
    brightness: Brightness.light,
    primary: AppColors.sepiaPrimary,
    onPrimary: AppColors.sepiaOnPrimary,
    secondary: AppColors.sepiaSecondary,
    surface: AppColors.sepiaSurface,
    surfaceContainer: AppColors.sepiaSurfaceContainer,
    surfaceContainerHigh: AppColors.sepiaSurfaceContainerHigh,
    onSurface: AppColors.sepiaOnSurface,
    onSurfaceVariant: AppColors.sepiaOnSurfaceVariant,
    outline: AppColors.sepiaOutline,
    error: AppColors.sepiaError,
  );

  static ThemeData _build({
    required Brightness brightness,
    required Color primary,
    required Color onPrimary,
    required Color secondary,
    required Color surface,
    required Color surfaceContainer,
    required Color surfaceContainerHigh,
    required Color onSurface,
    required Color onSurfaceVariant,
    required Color outline,
    required Color error,
  }) {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.seed,
      brightness: brightness,
    ).copyWith(
      primary: primary,
      onPrimary: onPrimary,
      secondary: secondary,
      surface: surface,
      surfaceContainer: surfaceContainer,
      surfaceContainerHigh: surfaceContainerHigh,
      surfaceContainerLow: surfaceContainer,
      surfaceContainerHighest: surfaceContainerHigh,
      onSurface: onSurface,
      onSurfaceVariant: onSurfaceVariant,
      outline: outline,
      outlineVariant: outline.withValues(alpha: 0.4),
      error: error,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      // A flat, quiet chrome: the BRD asks for maximum reading area and minimum interface.
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surfaceContainer,
        indicatorColor: scheme.primary.withValues(alpha: 0.18),
        elevation: 0,
      ),
      cardTheme: CardThemeData(
        color: scheme.surfaceContainer,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        margin: EdgeInsets.zero,
      ),
      listTileTheme: const ListTileThemeData(
        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: scheme.surfaceContainer,
        selectedColor: scheme.primary.withValues(alpha: 0.18),
        side: BorderSide(color: scheme.outlineVariant),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      dividerTheme: DividerThemeData(color: scheme.outlineVariant, space: 1, thickness: 1),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainer,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: scheme.primary,
        linearTrackColor: scheme.outlineVariant,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: scheme.inverseSurface,
        contentTextStyle: TextStyle(color: scheme.onInverseSurface),
      ),
    );
  }

  /// The colour behind the pages in the reader, per theme.
  static Color readerGutter(ReaderThemeMode mode) => switch (mode) {
        ReaderThemeMode.light => AppColors.lightReaderGutter,
        ReaderThemeMode.dark => AppColors.darkReaderGutter,
        ReaderThemeMode.sepia => AppColors.sepiaReaderGutter,
        ReaderThemeMode.night => AppColors.nightReaderGutter,
      };
}
