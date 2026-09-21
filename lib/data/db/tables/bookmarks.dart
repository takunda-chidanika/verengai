import 'package:drift/drift.dart';

import 'package:verengai/data/db/tables/documents.dart';

/// A saved page. One per page per document, so the reader's bookmark control is a true toggle.
@DataClassName('Bookmark')
@TableIndex(name: 'idx_bookmarks_doc_page', columns: {#documentId, #pageNumber})
class Bookmarks extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get documentId =>
      integer().references(Documents, #id, onDelete: KeyAction.cascade)();
  IntColumn get pageNumber => integer()();

  /// Optional label. Null shows as just the page number in the bookmarks list.
  TextColumn get title => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  @override
  List<Set<Column<Object>>> get uniqueKeys => [
        {documentId, pageNumber},
      ];
}
