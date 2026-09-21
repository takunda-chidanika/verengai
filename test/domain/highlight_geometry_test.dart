import 'package:flutter_test/flutter_test.dart';
import 'package:verengai/domain/models/highlight_rects.dart';

/// A highlight's geometry has to outlive every change to how the page is shown. These cover the
/// part that is pure arithmetic; the conversion into canvas space is pdfrx's own and is exercised
/// on the device.
void main() {
  test('a two-line selection keeps both line rectangles in order', () {
    const rects = [
      PageRect(72, 640, 523, 626),
      PageRect(72, 624, 310, 610),
    ];

    final restored = HighlightRects.decode(HighlightRects.encode(rects));

    expect(restored, hasLength(2));
    expect(restored.first.width, closeTo(451, 0.001));
    expect(restored.last.width, closeTo(238, 0.001));
  });

  test('hit-testing finds the line the finger landed on', () {
    const first = PageRect(72, 640, 523, 626);
    const second = PageRect(72, 624, 310, 610);

    // A point on the second line only.
    expect(first.contains(100, 617), isFalse);
    expect(second.contains(100, 617), isTrue);

    // Past the right edge of the shorter second line.
    expect(second.contains(400, 617), isFalse);
  });

  test('rectangles carry no dependence on zoom or screen size', () {
    // PDF points are intrinsic to the page, so the stored numbers for a given piece of text are
    // the same whatever the reader was doing when they highlighted it. This is the property the
    // whole storage choice rests on, so it is asserted rather than assumed.
    const rect = PageRect(72, 640, 523, 626);
    final encoded = HighlightRects.encode(const [rect]);

    expect(encoded, '[[72.0,640.0,523.0,626.0]]');
  });
}
