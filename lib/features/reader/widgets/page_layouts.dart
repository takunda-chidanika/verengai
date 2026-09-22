import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:verengai/domain/models/enums.dart';

/// How pages are arranged in the viewer.
///
/// Always a vertical stack. Reading moves up and down only, so there is no horizontal arrangement
/// to choose between - pages either flow continuously or advance one at a time, and both stack the
/// same way.
abstract final class PageLayouts {
  /// Gap between pages, and the margin around the document, in page points.
  static const _margin = 12.0;

  /// The layout function for a page mode, or null to keep pdfrx's own continuous strip.
  static PdfPageLayout Function(List<PdfPage>, PdfViewerParams)? forMode(PageMode mode) {
    // pdfrx's default is already a continuous vertical strip, which is exactly right.
    return mode == PageMode.continuous ? null : _vertical;
  }

  /// Pages stacked, each centred horizontally in a column as wide as the widest page.
  ///
  /// Uniform column width matters: without it a landscape plate among portrait pages would shift
  /// every following page sideways, which is precisely the drift the reader is meant to prevent.
  static PdfPageLayout _vertical(List<PdfPage> pages, PdfViewerParams params) {
    final widest = pages.fold<double>(0, (value, page) => math.max(value, page.width));
    final rects = <Rect>[];
    var y = _margin;

    for (final page in pages) {
      final left = _margin + (widest - page.width) / 2;
      rects.add(Rect.fromLTWH(left, y, page.width, page.height));
      y += page.height + _margin;
    }

    return PdfPageLayout(
      pageLayouts: rects,
      documentSize: Size(widest + _margin * 2, y),
    );
  }
}
