import 'dart:math' as math;

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:verengai/core/theme/reader_theme.dart';
import 'package:verengai/domain/models/enums.dart';

/// WCAG contrast ratio between two opaque colours.
double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

void main() {
  group('night wash', () {
    test('runs from the warm end to the deep end', () {
      expect(ReaderTheme.nightWash(0), ReaderTheme.nightWarm);
      expect(ReaderTheme.nightWash(1), ReaderTheme.nightDeep);
    });

    test('gets darker as the strength rises', () {
      final steps = [0.0, 0.25, 0.5, 0.75, 1.0]
          .map((s) => ReaderTheme.nightWash(s).computeLuminance())
          .toList();
      for (var i = 1; i < steps.length; i++) {
        expect(steps[i], lessThan(steps[i - 1]), reason: 'step $i is not darker');
      }
    });

    test('clamps strengths outside 0 to 1', () {
      expect(ReaderTheme.nightWash(-1), ReaderTheme.nightWarm);
      expect(ReaderTheme.nightWash(2), ReaderTheme.nightDeep);
    });

    // Multiply leaves black text black, so the page colour is what text is read against.
    test('keeps black text readable at its deepest', () {
      expect(
        _contrast(const Color(0xFF000000), ReaderTheme.nightWash(1)),
        greaterThanOrEqualTo(4.5),
      );
    });
  });

  test('night does not invert, so highlight colours pass through untouched', () {
    const yellow = Color(0xFFFFE066);
    expect(ReaderTheme.inverts(ReaderThemeMode.night, true), isFalse);
    expect(ReaderTheme.compensate(yellow, ReaderThemeMode.night, true), yellow);
  });
}
