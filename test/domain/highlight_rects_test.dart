import 'package:flutter_test/flutter_test.dart';
import 'package:verengai/domain/models/highlight_rects.dart';

void main() {
  test('encodes and decodes a multi-line selection', () {
    const rects = [
      PageRect(72.5, 640.25, 523.75, 626.5),
      PageRect(72.5, 624.0, 310.125, 610.25),
    ];

    expect(HighlightRects.decode(HighlightRects.encode(rects)), rects);
  });

  test('an empty selection round-trips to an empty list', () {
    expect(HighlightRects.decode(HighlightRects.encode(const [])), isEmpty);
    expect(HighlightRects.decode(''), isEmpty);
  });

  test('malformed stored geometry is ignored rather than thrown', () {
    // A row written by a future version, or one corrupted on disk, must not crash the reader.
    expect(HighlightRects.decode('[[1,2,3]]'), isEmpty);
    expect(HighlightRects.decode('{"unexpected": true}'), isEmpty);
  });

  test('hit-testing works whichever way round the vertical bounds are', () {
    // PDF user space is y-up, so top is numerically larger than bottom.
    const rect = PageRect(10, 100, 200, 80);
    expect(rect.contains(50, 90), isTrue);
    expect(rect.contains(50, 120), isFalse);
    expect(rect.contains(5, 90), isFalse);
  });

  test('reports its own size', () {
    const rect = PageRect(10, 100, 210, 80);
    expect(rect.width, 200);
    expect(rect.height, 20);
  });
}
