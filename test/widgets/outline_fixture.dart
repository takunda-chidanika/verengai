import 'package:pdfrx/pdfrx.dart';

PdfOutlineNode _node(
  String title, {
  int? page,
  List<PdfOutlineNode> children = const [],
}) =>
    PdfOutlineNode(
      title: title,
      dest: page == null ? null : PdfDest(page, PdfDestCommand.fit, null),
      children: children,
    );

/// A textbook outline: parts with no destination of their own, chapters, and sections below those.
///
/// The long section titles are deliberate - a real outline entry is a sentence, not a word, and a
/// short one would hide the overflow this suite exists to catch.
final deepOutline = <PdfOutlineNode>[
  _node('Front matter', page: 1),
  _node('Part I - Foundations of Institutional Analysis', children: [
    _node('1. Strategy, Structure and the Problem of Capacity', page: 10, children: [
      _node('1.1 Five forces revisited in a developing-economy context', page: 12),
      _node('1.2 Value chains and the limits of comparative advantage', page: 18),
    ]),
    _node('2. Innovation Systems and Absorptive Capacity', page: 30),
  ]),
  _node('Part II - Longitudinal Evidence, 2009 to 2024', page: 60, children: [
    _node('3. Method, Sampling and Attrition', page: 61),
  ]),
];
