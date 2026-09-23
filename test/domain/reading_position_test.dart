import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:verengai/domain/models/reading_snapshot.dart';
import 'package:verengai/domain/services/reading_position.dart';

/// A page as the viewer would lay it out: 600 wide, 800 tall, sitting part way down the document.
const _pageRect = Rect.fromLTWH(0, 4000, 600, 800);

void main() {
  group('capture', () {
    test('records the viewport as a fraction of the page', () {
      final snapshot = ReadingPosition.capture(
        documentId: 1,
        pageNumber: 47,
        pageRect: _pageRect,
        documentWidth: _pageRect.width,
        // A third of the way down page 47, hard against its left edge.
        visibleRect: const Rect.fromLTWH(0, 4000 + 800 / 3, 600, 800),
        viewWidth: 600,
        currentZoom: 1,
      );

      expect(snapshot.pageNumber, 47);
      expect(snapshot.pageOffsetX, 0);
      expect(snapshot.pageOffsetY, closeTo(1 / 3, 0.0001));
      expect(snapshot.zoomRelative, 1, reason: 'a page spanning the viewport is fit-width');
    });

    test('expresses zoom as a multiple of fit-width', () {
      // The viewport is half the page's width, so the page is being viewed at 2x fit-width.
      final snapshot = ReadingPosition.capture(
        documentId: 1,
        pageNumber: 1,
        pageRect: _pageRect,
        documentWidth: _pageRect.width,
        visibleRect: const Rect.fromLTWH(0, 4000, 300, 400),
        viewWidth: 300,
        currentZoom: 1,
      );

      expect(snapshot.zoomRelative, 2);
      expect(snapshot.zoomPercent, 200);
    });

    test('survives a page of zero size rather than dividing by it', () {
      final snapshot = ReadingPosition.capture(
        documentId: 1,
        pageNumber: 1,
        pageRect: Rect.zero,
        documentWidth: 0,
        visibleRect: const Rect.fromLTWH(0, 0, 600, 800),
        viewWidth: 600,
        currentZoom: 1,
      );

      expect(snapshot.pageOffsetX, 0);
      expect(snapshot.pageOffsetY, 0);
      expect(snapshot.zoomRelative.isFinite, isTrue);
    });
  });

  group('restore', () {
    test('returns to the same place on the same screen', () {
      const visible = Rect.fromLTWH(60, 4200, 600, 800);
      final snapshot = ReadingPosition.capture(
        documentId: 1,
        pageNumber: 47,
        pageRect: _pageRect,
        documentWidth: _pageRect.width,
        visibleRect: visible,
        viewWidth: 600,
        currentZoom: 1,
      );

      final offset = ReadingPosition.offsetFor(snapshot, _pageRect);

      expect(offset.dx, closeTo(visible.left, 0.0001));
      expect(offset.dy, closeTo(visible.top, 0.0001));
    });

    test('lands on the same part of the page after the document is relaid out', () {
      // Captured in portrait, restored in landscape: the page is wider, and it has moved because
      // every page before it changed height too. Absolute offsets would be meaningless here.
      final snapshot = ReadingPosition.capture(
        documentId: 1,
        pageNumber: 47,
        pageRect: _pageRect,
        documentWidth: _pageRect.width,
        visibleRect: const Rect.fromLTWH(0, 4000 + 200, 600, 800),
        viewWidth: 600,
        currentZoom: 1,
      );

      const rotated = Rect.fromLTWH(0, 9000, 1200, 1600);
      final offset = ReadingPosition.offsetFor(snapshot, rotated);
      final zoom = ReadingPosition.zoomFor(
        snapshot,
        documentWidth: rotated.width,
        viewWidth: 1200,
      );

      // A quarter of the way down the page, wherever that page now is and however big it now is.
      expect(offset.dy, closeTo(9000 + 1600 * 0.25, 0.0001));
      expect(offset.dx, 0);
      expect(zoom, 1, reason: 'fit-width is still fit-width on a wider screen');
    });

    test('keeps the reader at the same magnification on a different screen', () {
      final snapshot = ReadingPosition.capture(
        documentId: 1,
        pageNumber: 10,
        pageRect: _pageRect,
        documentWidth: _pageRect.width,
        visibleRect: const Rect.fromLTWH(0, 4000, 480, 640),
        viewWidth: 480,
        currentZoom: 1,
      );
      expect(snapshot.zoomRelative, closeTo(1.25, 0.0001));

      // Same document opened on a wider screen: 1.25x fit-width now means a larger absolute zoom.
      final zoom = ReadingPosition.zoomFor(
        snapshot,
        documentWidth: _pageRect.width,
        viewWidth: 900,
      );
      expect(zoom, closeTo(1.25 * (900 / 600), 0.0001));
    });
  });

  group('snapshot equality', () {
    test('ignores sub-pixel jitter so idle scrolling does not churn the database', () {
      const a = ReadingSnapshot(
        documentId: 1,
        pageNumber: 5,
        pageOffsetX: 0,
        pageOffsetY: 0.5,
        zoomRelative: 1,
      );
      const b = ReadingSnapshot(
        documentId: 1,
        pageNumber: 5,
        pageOffsetX: 0,
        pageOffsetY: 0.50001,
        zoomRelative: 1,
      );

      expect(a, b);
    });

    test('treats a real movement as a change', () {
      const a = ReadingSnapshot(
        documentId: 1,
        pageNumber: 5,
        pageOffsetX: 0,
        pageOffsetY: 0.5,
        zoomRelative: 1,
      );
      const b = ReadingSnapshot(
        documentId: 1,
        pageNumber: 5,
        pageOffsetX: 0,
        pageOffsetY: 0.52,
        zoomRelative: 1,
      );

      expect(a, isNot(b));
    });
  });
}
