import 'dart:ui';

import 'package:pdfrx/pdfrx.dart';

import 'package:verengai/core/theme/reader_theme.dart';
import 'package:verengai/core/utils/pdf_geometry.dart';
import 'package:verengai/data/db/app_database.dart';
import 'package:verengai/domain/models/enums.dart';

/// Draws highlights and underlines over the rendered page.
///
/// Nothing is written into the PDF - BRD section 17 is explicit that the source file is never
/// modified - so the marks are painted on every frame from the rectangles stored alongside the
/// document. The canvas here is in document coordinates and `pageRect` is where this page sits in
/// them, which is exactly what the stored PDF-space rectangles convert into.
PdfViewerPagePaintCallback buildHighlightPainter({
  required Map<int, List<Highlight>> byPage,
  required ReaderThemeMode themeMode,
  required bool invertPages,
}) {
  return (Canvas canvas, Rect pageRect, PdfPage page) {
    final highlights = byPage[page.pageNumber];
    if (highlights == null || highlights.isEmpty) return;

    for (final highlight in highlights) {
      // The marks are painted inside the reading-theme filter, so in inverted dark mode their
      // colour would be inverted too. Pre-compensating means the reader sees the colour they
      // actually picked.
      final colour = ReaderTheme.compensate(
        Color(highlight.colour),
        themeMode,
        invertPages,
      );

      for (final stored in highlight.rects) {
        final rect = stored.resolve(page: page, pageRect: pageRect);
        if (rect.isEmpty) continue;

        switch (highlight.style) {
          case HighlightStyle.highlight:
            canvas.drawRect(
              rect,
              Paint()
                // Multiply keeps the marker under the glyphs. A plain translucent fill sits over
                // them and greys the text; multiply can only darken, so black text stays black.
                ..blendMode = BlendMode.multiply
                ..color = colour.withValues(alpha: 0.45),
            );
          case HighlightStyle.underline:
            final y = rect.bottom - 1;
            canvas.drawLine(
              Offset(rect.left, y),
              Offset(rect.right, y),
              Paint()
                ..color = colour
                ..strokeWidth = 2
                ..strokeCap = StrokeCap.round,
            );
        }
      }
    }
  };
}

/// Groups a document's highlights by the page they belong to, so the paint callback is a map
/// lookup rather than a scan of every highlight in the book.
Map<int, List<Highlight>> groupByPage(List<Highlight> highlights) {
  final byPage = <int, List<Highlight>>{};
  for (final highlight in highlights) {
    byPage.putIfAbsent(highlight.pageNumber, () => []).add(highlight);
  }
  return byPage;
}
