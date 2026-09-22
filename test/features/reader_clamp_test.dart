import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:verengai/features/reader/widgets/reader_clamp.dart';

void main() {
  // A phone-shaped viewport and a portrait page laid out at its natural size.
  const viewSize = Size(400, 800);
  const documentSize = Size(600, 800);
  const fitWidth = 400 / 600; // 0.666...

  ClampedView clamp({
    double zoom = fitWidth,
    Offset position = const Offset(300, 400),
    Size document = documentSize,
  }) =>
      clampToVertical(
        zoom: zoom,
        position: position,
        viewSize: viewSize,
        documentSize: document,
      );

  group('zoom', () {
    test('cannot go below fit-width', () {
      // Zooming out further would leave the page narrower than the screen, with slack either side.
      expect(clamp(zoom: 0.2).zoom, closeTo(fitWidth, 0.0001));
    });

    test('is left alone above fit-width', () {
      expect(clamp(zoom: 2).zoom, 2);
    });

    test('fit-width itself is allowed', () {
      expect(clamp(zoom: fitWidth).zoom, closeTo(fitWidth, 0.0001));
    });
  });

  group('horizontal', () {
    test('is pinned to the centre while the page fits the screen', () {
      // Whatever sideways gesture produced this position, it moves nothing.
      final left = clamp(position: const Offset(0, 400));
      final right = clamp(position: const Offset(600, 400));

      expect(left.position.dx, 300);
      expect(right.position.dx, 300);
    });

    test('unlocks once zoomed in past fit-width', () {
      // At 2x the content is wider than the viewport, so panning sideways is how you read the rest
      // of a line.
      final panned = clamp(zoom: 2, position: const Offset(400, 400));

      expect(panned.position.dx, isNot(300));
      expect(panned.position.dx, 400);
    });

    test('still cannot be panned past the edge of the page', () {
      final tooFar = clamp(zoom: 2, position: const Offset(10000, 400));
      final halfWidth = viewSize.width / 2 / 2;

      expect(tooFar.position.dx, documentSize.width - halfWidth);
    });

    test('a landscape page also fits the width rather than overflowing it', () {
      // The case that started this: a wide page must not be scrollable sideways either.
      const landscape = Size(1200, 600);
      final result = clamp(zoom: 0.1, position: const Offset(600, 300), document: landscape);

      expect(result.zoom, closeTo(400 / 1200, 0.0001));
      expect(result.position.dx, 600, reason: 'centred, because it exactly fills the width');
    });
  });

  group('vertical', () {
    // A real document is a strip of pages, far taller than the screen.
    const strip = Size(600, 6000);

    test('scrolls freely within the document', () {
      expect(clamp(document: strip, position: const Offset(300, 2000)).position.dy, 2000);
    });

    test('stops at the top and bottom', () {
      final halfHeight = viewSize.height / 2 / fitWidth;

      expect(
        clamp(document: strip, position: const Offset(300, -500)).position.dy,
        closeTo(halfHeight, 0.0001),
      );
      expect(
        clamp(document: strip, position: const Offset(300, 99999)).position.dy,
        closeTo(strip.height - halfHeight, 0.0001),
      );
    });

    test('a document shorter than the viewport is centred rather than scrollable', () {
      // Nothing is off-screen vertically, so there is nothing to scroll to - and the bounds invert,
      // which must not throw or produce a nonsense position.
      final short = clamp(document: const Size(600, 50), position: const Offset(300, 0));

      expect(short.position.dy.isFinite, isTrue);
      expect(
        clamp(document: const Size(600, 50), position: const Offset(300, 9999)).position.dy,
        short.position.dy,
        reason: 'it cannot be moved, whichever way you drag',
      );
    });
  });

  test('a degenerate page is left alone rather than dividing by zero', () {
    final result = clamp(document: Size.zero);
    expect(result.zoom, fitWidth);
    expect(result.position, const Offset(300, 400));
  });
}
