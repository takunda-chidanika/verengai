import 'package:flutter/material.dart';

/// Verengai's palette, taken from the logo: a metallic amber mark on near-black.
///
/// The gold seeds all three Material schemes so the app reads as one product whether the user is in
/// Light, Dark or Sepia. Sepia is not a tinted Light - it is a warm paper surface with ink-brown
/// text, because a reading theme that only shifts the background looks grubby rather than restful.
abstract final class AppColors {
  /// The gold of the logo's "V". Seeds every scheme.
  static const seed = Color(0xFFC9A227);

  /// The logo's own background. Also the adaptive icon and splash background.
  static const nearBlack = Color(0xFF0E0E10);

  // Light
  static const lightPrimary = Color(0xFF7A5C00);
  static const lightOnPrimary = Color(0xFFFFFFFF);
  static const lightSecondary = Color(0xFF6B5D3F);
  static const lightSurface = Color(0xFFFDFCF8);
  static const lightSurfaceContainer = Color(0xFFF3F0E8);
  static const lightSurfaceContainerHigh = Color(0xFFEDE9DF);
  static const lightOnSurface = Color(0xFF1C1B16);
  static const lightOnSurfaceVariant = Color(0xFF4E4A3F);
  static const lightOutline = Color(0xFF807A6B);
  static const lightError = Color(0xFFB3261E);
  static const lightReaderGutter = Color(0xFFE8E5DD);

  // Dark
  static const darkPrimary = Color(0xFFE3B341);
  static const darkOnPrimary = Color(0xFF1A1400);
  static const darkSecondary = Color(0xFFD8C49A);
  static const darkSurface = nearBlack;
  static const darkSurfaceContainer = Color(0xFF1A1A1D);
  static const darkSurfaceContainerHigh = Color(0xFF232326);
  static const darkOnSurface = Color(0xFFEDE8DC);
  static const darkOnSurfaceVariant = Color(0xFFB8B2A3);
  static const darkOutline = Color(0xFF5C5850);
  static const darkError = Color(0xFFF2B8B5);
  static const darkReaderGutter = Color(0xFF000000);

  // Sepia
  static const sepiaPrimary = Color(0xFF8B6B1F);
  static const sepiaOnPrimary = Color(0xFFFFF8E7);
  static const sepiaSecondary = Color(0xFF7A6748);
  static const sepiaSurface = Color(0xFFF4ECD8);
  static const sepiaSurfaceContainer = Color(0xFFEAE0C8);
  static const sepiaSurfaceContainerHigh = Color(0xFFE2D6BC);
  static const sepiaOnSurface = Color(0xFF5B4636);
  static const sepiaOnSurfaceVariant = Color(0xFF6F5B48);
  static const sepiaOutline = Color(0xFF9C876B);
  static const sepiaError = Color(0xFF9C3A2E);
  static const sepiaReaderGutter = Color(0xFFE6DCC3);

  // Night - the reader's warm, dimmed page. The surround stays a deep warm brown so no bright
  // gutter shows between pages in a dark room.
  static const nightReaderGutter = Color(0xFF2A2119);

  /// Highlighter colours offered in the reader's selection toolbar.
  static const highlightYellow = Color(0xFFFFE066);
  static const highlightGreen = Color(0xFFA7E8A0);
  static const highlightBlue = Color(0xFF9FD3FF);
  static const highlightPink = Color(0xFFFFB3D1);
  static const highlightOrange = Color(0xFFFFC078);
  static const highlightRed = Color(0xFFFF8A80);
  static const highlightPurple = Color(0xFFC9B0FF);
  static const highlightTeal = Color(0xFF80DED0);

  static const highlightPalette = <Color>[
    highlightYellow,
    highlightGreen,
    highlightBlue,
    highlightPink,
    highlightOrange,
    highlightRed,
    highlightPurple,
    highlightTeal,
  ];
}
