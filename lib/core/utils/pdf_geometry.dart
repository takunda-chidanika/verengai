import 'dart:ui';

import 'package:pdfrx/pdfrx.dart';

import 'package:verengai/domain/models/highlight_rects.dart';

/// Moves rectangles between the two coordinate systems the reader cares about.
///
/// Highlights are stored in PDF user space - origin bottom-left, y increasing upwards, intrinsic to
/// the page - because those numbers do not change when the reader zooms, rotates the device or
/// switches page mode. Painting needs them in the viewer's document space instead, which pdfrx
/// derives from the page's current rectangle.
extension PageRectGeometry on PageRect {
  PdfRect toPdfRect() => PdfRect(left, top, right, bottom);

  /// Where this rectangle falls on the canvas handed to a page paint callback.
  Rect resolve({required PdfPage page, required Rect pageRect}) =>
      toPdfRect().toRectInDocument(page: page, pageRect: pageRect);
}

extension PdfRectGeometry on PdfRect {
  PageRect toPageRect() => PageRect(left, top, right, bottom);
}
