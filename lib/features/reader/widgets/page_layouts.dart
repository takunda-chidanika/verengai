import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:pdfrx/pdfrx.dart';

import 'package:verengai/domain/models/enums.dart';

/// How pages are arranged in the viewer.
///
/// pdfrx's default is a continuous vertical strip, which is what most reading wants. The other three
/// combinations the BRD asks for - single page, and horizontal advance - are built here, because a
/// layout function is the only place pdfrx lets you decide where pages sit.
abstract final class PageLayouts {
  /// Gap between pages, and the margin around the document, in page points.
  static const _margin = 12.0;

  /// Returns the layout function for a mode and direction, or null to keep pdfrx's default.
  static PdfPageLayout Function(List<PdfPage>, PdfViewerParams)? forMode(
    PageMode mode,
    ReadingDirection direction,
  ) {
    if (mode == PageMode.continuous && direction == ReadingDirection.vertical) {
      return null; // pdfrx's own vertical strip is exactly right.
    }
    return direction == ReadingDirection.horizontal ? _horizontal : _vertical;
  }

  /// Pages side by side, each centred vertically in a band as tall as the tallest page.
  ///
  /// Uniform band height matters: without it a landscape plate among portrait pages would shift
  /// every following page vertically, and snapping would land mid-page.
  static PdfPageLayout _horizontal(List<PdfPage> pages, PdfViewerParams params) {
    final tallest = pages.fold<double>(0, (value, page) => math.max(value, page.height));
    final rects = <Rect>[];
    var x = _margin;

    for (final page in pages) {
      final top = _margin + (tallest - page.height) / 2;
      rects.add(Rect.fromLTWH(x, top, page.width, page.height));
      x += page.width + _margin;
    }

    return PdfPageLayout(
      pageLayouts: rects,
      documentSize: Size(x, tallest + _margin * 2),
    );
  }

  /// Pages stacked, each centred horizontally in a column as wide as the widest page.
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
