import 'package:drift/drift.dart';

import 'package:verengai/data/db/tables/documents.dart';

/// A note attached to a page. Unlike bookmarks a page may carry several.
@DataClassName('Note')
@TableIndex(name: 'idx_notes_doc_page', columns: {#documentId, #pageNumber})
class Notes extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get documentId =>
      integer().references(Documents, #id, onDelete: KeyAction.cascade)();
  IntColumn get pageNumber => integer()();
  TextColumn get content => text()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}
