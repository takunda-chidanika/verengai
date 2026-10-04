import 'package:flutter_test/flutter_test.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:verengai/features/reader/widgets/outline_tree.dart';

PdfOutlineNode node(
  String title, {
  int? page,
  List<PdfOutlineNode> children = const [],
}) =>
    PdfOutlineNode(
      title: title,
      dest: page == null ? null : PdfDest(page, PdfDestCommand.fit, null),
      children: children,
    );

void main() {
  // A textbook outline: parts, chapters, sections.
  final outline = [
    node('Front matter', page: 1),
    node('Part I', children: [
      node('1. Strategy', page: 10, children: [
        node('1.1 Five forces', page: 12),
        node('1.2 Value chains', page: 18),
      ]),
      node('2. Innovation', page: 30),
    ]),
    node('Part II', page: 60),
  ];

  group('flattening', () {
    test('keeps depth for indentation', () {
      final rows = flattenOutline(outline);

      expect(rows.map((r) => r.title).take(4),
          ['Front matter', 'Part I', '1. Strategy', '2. Innovation']);
      expect(rows.firstWhere((r) => r.title == '1. Strategy').depth, 1);
    });

    test('collapses deep levels so a phone can read it', () {
      final rows = flattenOutline(outline);

      // 1.1 and 1.2 sit at depth 2 and stay folded away until asked for.
      expect(rows.map((r) => r.title), isNot(contains('1.1 Five forces')));
    });

    test('expands a branch when asked', () {
      final rows = flattenOutline(outline);
      final strategy = rows.firstWhere((r) => r.title == '1. Strategy');

      final expanded = flattenOutline(outline, expanded: {strategy.index});

      expect(expanded.map((r) => r.title), contains('1.1 Five forces'));
    });

    test('an empty outline flattens to nothing', () {
      expect(flattenOutline(const []), isEmpty);
    });
  });

  group('navigability', () {
    test('a heading with no destination is not a button', () {
      // "Part I" is a label above its chapters, with nowhere to go.
      final rows = flattenOutline(outline);
      final part = rows.firstWhere((r) => r.title == 'Part I');

      expect(part.isNavigable, isFalse);
      expect(part.pageNumber, isNull);
    });

    test('an entry with a destination is', () {
      final rows = flattenOutline(outline);
      expect(rows.firstWhere((r) => r.title == '2. Innovation').isNavigable, isTrue);
    });
  });

  group('where you are', () {
    test('picks the entry you are inside', () {
      final rows = flattenOutline(outline);
      final current = currentOutlineIndex(rows, 35);

      expect(rows[current!].title, '2. Innovation');
    });

    test('picks the last entry when past them all', () {
      final rows = flattenOutline(outline);
      expect(rows[currentOutlineIndex(rows, 999)!].title, 'Part II');
    });

    test('returns nothing before the first entry', () {
      // Front matter genuinely is not in the table of contents.
      final rows = flattenOutline([node('Chapter 1', page: 10)]);
      expect(currentOutlineIndex(rows, 3), isNull);
    });

    test('ignores entries with no destination', () {
      final rows = flattenOutline(outline);
      final current = currentOutlineIndex(rows, 65);

      expect(rows[current!].title, 'Part II', reason: 'a label cannot be where you are');
    });

    test('an empty outline has no current entry', () {
      expect(currentOutlineIndex(const [], 5), isNull);
    });
  });
}
