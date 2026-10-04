import 'package:pdfrx/pdfrx.dart';

/// One row of a flattened table of contents.
class OutlineRow {
  const OutlineRow({
    required this.node,
    required this.depth,
    required this.index,
  });

  final PdfOutlineNode node;

  /// How far in it sits, for indentation.
  final int depth;

  /// Position in the flattened list, which is what the current-position lookup returns.
  final int index;

  String get title => node.title.trim();

  /// The page it points at, or null for a heading that is only a label.
  ///
  /// A PDF outline may carry entries with no destination at all - a part title above its chapters,
  /// say - and those must not render as buttons that do nothing when pressed.
  int? get pageNumber => node.dest?.pageNumber;

  bool get isNavigable => node.dest != null;
}

/// Flattens the outline into rows, keeping depth for indentation.
///
/// [maxDepth] stops a three-level textbook outline arriving fully expanded on a phone, where it is
/// unreadable. Deeper entries are reachable by expanding, not lost.
List<OutlineRow> flattenOutline(
  List<PdfOutlineNode> nodes, {
  int maxDepth = 1,
  Set<int> expanded = const {},
}) {
  final rows = <OutlineRow>[];

  void visit(List<PdfOutlineNode> level, int depth) {
    for (final node in level) {
      final row = OutlineRow(node: node, depth: depth, index: rows.length);
      rows.add(row);

      if (node.children.isEmpty) continue;
      // Shallow levels are open by default; deeper ones only once asked for.
      if (depth < maxDepth || expanded.contains(row.index)) {
        visit(node.children, depth + 1);
      }
    }
  }

  visit(nodes, 0);
  return rows;
}

/// The row the reader is currently inside.
///
/// The deepest entry at or before the current page, so a sixty-entry contents opens at your chapter
/// rather than at the title page. Returns null before the first entry with a destination - the front
/// matter of a book genuinely is not in its table of contents.
int? currentOutlineIndex(List<OutlineRow> rows, int pageNumber) {
  int? best;
  var bestPage = 0;

  for (final row in rows) {
    final page = row.pageNumber;
    if (page == null || page > pageNumber) continue;
    // Later entries win ties, which is what makes the deepest match the one that sticks.
    if (page >= bestPage) {
      bestPage = page;
      best = row.index;
    }
  }
  return best;
}
