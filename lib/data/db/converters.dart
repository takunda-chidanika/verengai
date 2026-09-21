import 'package:drift/drift.dart';

import 'package:verengai/domain/models/highlight_rects.dart';

/// Stores a highlight's line rectangles as a JSON array of `[left, top, right, bottom]`.
///
/// Kept as text rather than a child table: the rectangles are only ever read and written as a whole
/// set belonging to one highlight, so a join would buy nothing and cost a second table.
class HighlightRectsConverter extends TypeConverter<List<PageRect>, String>
    with JsonTypeConverter<List<PageRect>, String> {
  const HighlightRectsConverter();

  @override
  List<PageRect> fromSql(String fromDb) => HighlightRects.decode(fromDb);

  @override
  String toSql(List<PageRect> value) => HighlightRects.encode(value);
}
