import 'dart:convert';

/// A rectangle on a PDF page, in PDF points.
///
/// PDF user space has its origin at the bottom-left with y increasing upwards, so [top] is
/// numerically greater than [bottom]. These coordinates are intrinsic to the page: they do not move
/// when the user zooms, rotates the device or switches page mode, which is exactly why highlights
/// are stored this way rather than as screen or layout offsets.
class PageRect {
  const PageRect(this.left, this.top, this.right, this.bottom);

  final double left;
  final double top;
  final double right;
  final double bottom;

  double get width => right - left;
  double get height => (top - bottom).abs();

  List<double> toJson() => [left, top, right, bottom];

  static PageRect fromJson(List<dynamic> json) => PageRect(
        (json[0] as num).toDouble(),
        (json[1] as num).toDouble(),
        (json[2] as num).toDouble(),
        (json[3] as num).toDouble(),
      );

  /// True when [x], [y] - also in PDF points - falls inside this rectangle.
  bool contains(double x, double y) {
    final lo = bottom < top ? bottom : top;
    final hi = bottom < top ? top : bottom;
    return x >= left && x <= right && y >= lo && y <= hi;
  }

  @override
  bool operator ==(Object other) =>
      other is PageRect &&
      other.left == left &&
      other.top == top &&
      other.right == right &&
      other.bottom == bottom;

  @override
  int get hashCode => Object.hash(left, top, right, bottom);

  @override
  String toString() => 'PageRect($left, $top, $right, $bottom)';
}

/// The rectangles covered by one highlight.
///
/// A selection that wraps across lines produces one rectangle per line fragment, so this is a list
/// rather than a single box.
abstract final class HighlightRects {
  static String encode(List<PageRect> rects) =>
      jsonEncode(rects.map((r) => r.toJson()).toList(growable: false));

  static List<PageRect> decode(String source) {
    if (source.isEmpty) return const [];
    final raw = jsonDecode(source);
    if (raw is! List) return const [];
    return raw
        .whereType<List<dynamic>>()
        .where((e) => e.length >= 4)
        .map(PageRect.fromJson)
        .toList(growable: false);
  }
}
