import 'package:drift/drift.dart';

import 'package:verengai/domain/models/enums.dart';
import 'package:verengai/data/db/converters.dart';
import 'package:verengai/data/db/tables/documents.dart';

/// A highlighted or underlined span of text.
///
/// Both the character range and the line rectangles are kept. The rectangles are what gets painted,
/// in PDF points so they survive zoom and rotation untouched; the range is what identifies the span
/// for removal and would allow the rectangles to be re-derived if a future version needed to.
///
/// Nothing here is written into the PDF - the marks are drawn over the rendered page at paint time.
@DataClassName('Highlight')
@TableIndex(name: 'idx_highlights_doc_page', columns: {#documentId, #pageNumber})
class Highlights extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get documentId =>
      integer().references(Documents, #id, onDelete: KeyAction.cascade)();
  IntColumn get pageNumber => integer()();

  /// Character offsets into the page's extracted text.
  IntColumn get startIndex => integer()();
  IntColumn get endIndex => integer()();

  TextColumn get selectedText => text()();

  /// One rectangle per line fragment, in PDF points.
  TextColumn get rects => text().map(const HighlightRectsConverter())();

  /// ARGB.
  IntColumn get colour => integer()();

  TextColumn get style =>
      textEnum<HighlightStyle>().withDefault(const Constant('highlight'))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}
