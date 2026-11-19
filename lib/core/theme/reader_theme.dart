import 'package:flutter/widgets.dart';

import 'package:verengai/domain/models/enums.dart';

/// Reading themes applied to the rendered page.
///
/// BRD section 17 is explicit: "Verengai does not modify the source PDF". So nothing here touches
/// the file. PDFium rasterises each page to its own white-backed bitmap and we post-process the
/// pixels on their way to the screen, which also means switching theme is instant and reversible.
abstract final class ReaderTheme {
  /// Inverts the page. Used as the first stage of the dark reading theme.
  static const _invert = <double>[
    -1, 0, 0, 0, 255, //
    0, -1, 0, 0, 255, //
    0, 0, -1, 0, 255, //
    0, 0, 0, 1, 0, //
  ];

  /// Warm paper. Multiply maps white to the paper colour and leaves black at black, so text keeps
  /// its contrast and figures keep their hue - which a hue-rotate or a translucent overlay would
  /// both wreck.
  static const _sepiaWash = Color(0xFFF4ECD8);

  /// Inverted white is a harsh pure white, so the dark theme knocks it back to a soft off-white.
  static const _darkWash = Color(0xFFE8E4DA);

  /// A plain dim for documents where inverting would ruin the images.
  static const _dimWash = Color(0xFF999999);

  /// The night theme's range: a soft warm page at strength 0, deep amber at 1. Night is the dark
  /// room without the inversion - text stays dark on a dimmed page, so nothing flips and figures
  /// keep their colours. The deep end is held where black text still clears 4.5:1 contrast.
  static const nightWarm = Color(0xFFF0D2A0);
  static const nightDeep = Color(0xFF9E7848);

  /// The night wash at [strength], from 0 (warm) to 1 (deep).
  static Color nightWash(double strength) =>
      Color.lerp(nightWarm, nightDeep, strength.clamp(0.0, 1.0))!;

  /// Wraps [child] in the filters for [mode].
  ///
  /// [invertPages] only applies to the dark theme. Inversion is right for text but wrong for a
  /// scanned plate or a colour figure, so an image-heavy document can fall back to dimming.
  /// [nightStrength] only applies to the night theme.
  static Widget apply({
    required ReaderThemeMode mode,
    required bool invertPages,
    double nightStrength = 0.5,
    required Widget child,
  }) {
    switch (mode) {
      case ReaderThemeMode.light:
        return child;

      case ReaderThemeMode.sepia:
        return ColorFiltered(
          colorFilter: const ColorFilter.mode(_sepiaWash, BlendMode.multiply),
          child: child,
        );

      case ReaderThemeMode.night:
        return ColorFiltered(
          colorFilter: ColorFilter.mode(nightWash(nightStrength), BlendMode.multiply),
          child: child,
        );

      case ReaderThemeMode.dark:
        if (!invertPages) {
          return ColorFiltered(
            colorFilter: const ColorFilter.mode(_dimWash, BlendMode.multiply),
            child: child,
          );
        }
        // Outer filter runs last: invert first, then soften the resulting white.
        return ColorFiltered(
          colorFilter: const ColorFilter.mode(_darkWash, BlendMode.multiply),
          child: ColorFiltered(
            colorFilter: const ColorFilter.matrix(_invert),
            child: child,
          ),
        );
    }
  }

  /// Whether page pixels are inverted under [mode].
  ///
  /// Highlights are painted *inside* the filtered subtree, so when the page is inverted their
  /// colour is inverted too. The painter pre-compensates using this, and the user sees the colour
  /// they actually picked.
  static bool inverts(ReaderThemeMode mode, bool invertPages) =>
      mode == ReaderThemeMode.dark && invertPages;

  /// Pre-compensates [colour] so it survives the page filter unchanged.
  static Color compensate(Color colour, ReaderThemeMode mode, bool invertPages) {
    if (!inverts(mode, invertPages)) return colour;
    return Color.from(
      alpha: colour.a,
      red: 1.0 - colour.r,
      green: 1.0 - colour.g,
      blue: 1.0 - colour.b,
    );
  }
}
