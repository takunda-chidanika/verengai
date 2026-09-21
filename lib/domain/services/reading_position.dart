import 'dart:ui';

import 'package:verengai/domain/models/reading_snapshot.dart';

/// The arithmetic behind resuming exactly where the reader stopped.
///
/// Kept free of pdfrx and of Flutter's widget layer so it can be tested against synthetic layouts -
/// this is the calculation BRD section 15 depends on, and a bug in it is invisible until someone
/// loses their place.
///
/// The conversion in both directions is between *layout* coordinates, which describe where pages
/// sit in the document at zoom 1, and a page-relative fraction, which describes where the reader was
/// on the page itself. Layout coordinates shift the moment the device rotates, the page mode
/// changes, or the viewer's margins differ; the fraction does not.
abstract final class ReadingPosition {
  /// Fit-width zoom for a page: how much the page must scale to span the viewport.
  ///
  /// Used as the unit for stored zoom, so 1.0 means fit-width on any screen and the BRD's
  /// "Zoom: 125%" means the same thing on a phone and a tablet.
  static double fitWidthZoom({required double viewWidth, required double pageWidth}) {
    if (pageWidth <= 0) return 1;
    return viewWidth / pageWidth;
  }

  /// Turns the current viewport into a storable snapshot.
  static ReadingSnapshot capture({
    required int documentId,
    required int pageNumber,
    required Rect pageRect,
    required Rect visibleRect,
    required double viewWidth,
    required double currentZoom,
  }) {
    final fit = fitWidthZoom(viewWidth: viewWidth, pageWidth: pageRect.width);
    return ReadingSnapshot(
      documentId: documentId,
      pageNumber: pageNumber,
      // Clamped to a page either side: a viewport can legitimately straddle a page boundary, but a
      // value far outside that range means the layout was mid-change and should not be trusted.
      pageOffsetX: pageRect.width <= 0
          ? 0
          : ((visibleRect.left - pageRect.left) / pageRect.width).clamp(-1.0, 1.0),
      pageOffsetY: pageRect.height <= 0
          ? 0
          : ((visibleRect.top - pageRect.top) / pageRect.height).clamp(-1.0, 1.0),
      zoomRelative: fit <= 0 ? 1 : currentZoom / fit,
    );
  }

  /// Where the viewport's top-left belongs, in layout coordinates.
  static Offset offsetFor(ReadingSnapshot snapshot, Rect pageRect) => Offset(
        pageRect.left + snapshot.pageOffsetX * pageRect.width,
        pageRect.top + snapshot.pageOffsetY * pageRect.height,
      );

  /// The absolute zoom that reproduces the stored relative zoom on this screen.
  static double zoomFor(
    ReadingSnapshot snapshot, {
    required Rect pageRect,
    required double viewWidth,
  }) =>
      snapshot.zoomRelative *
      fitWidthZoom(viewWidth: viewWidth, pageWidth: pageRect.width);
}
