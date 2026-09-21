import 'package:drift/drift.dart';

import 'package:verengai/data/db/app_database.dart';
import 'package:verengai/data/db/tables/bookmarks.dart';
import 'package:verengai/data/db/tables/highlights.dart';
import 'package:verengai/data/db/tables/notes.dart';

part 'annotation_dao.g.dart';

/// Bookmarks, notes and highlights.
///
/// They share a DAO because they share a shape - all three hang off a document and a page, all three
/// are listed on the details screen, and the reader touches all three together.
@DriftAccessor(tables: [Bookmarks, Notes, Highlights])
class AnnotationDao extends DatabaseAccessor<AppDatabase> with _$AnnotationDaoMixin {
  AnnotationDao(super.db);

  // --- bookmarks -------------------------------------------------------------------------------

  Stream<List<Bookmark>> watchBookmarks(int documentId) => (select(bookmarks)
        ..where((b) => b.documentId.equals(documentId))
        ..orderBy([(b) => OrderingTerm(expression: b.pageNumber)]))
      .watch();

  Future<Bookmark?> findBookmark(int documentId, int pageNumber) =>
      (select(bookmarks)
            ..where((b) => b.documentId.equals(documentId) & b.pageNumber.equals(pageNumber)))
          .getSingleOrNull();

  Stream<Bookmark?> watchBookmark(int documentId, int pageNumber) =>
      (select(bookmarks)
            ..where((b) => b.documentId.equals(documentId) & b.pageNumber.equals(pageNumber)))
          .watchSingleOrNull();

  Future<int> insertBookmark(BookmarksCompanion entry) => into(bookmarks).insert(entry);

  Future<int> renameBookmark(int id, String? title) =>
      (update(bookmarks)..where((b) => b.id.equals(id)))
          .write(BookmarksCompanion(title: Value(title)));

  Future<int> deleteBookmark(int id) =>
      (delete(bookmarks)..where((b) => b.id.equals(id))).go();

  Stream<int> watchBookmarkCount(int documentId) => _countFor(bookmarks, documentId);

  // --- notes -----------------------------------------------------------------------------------

  Stream<List<Note>> watchNotes(int documentId) => (select(notes)
        ..where((n) => n.documentId.equals(documentId))
        ..orderBy([
          (n) => OrderingTerm(expression: n.pageNumber),
          (n) => OrderingTerm(expression: n.createdAt),
        ]))
      .watch();

  Stream<List<Note>> watchNotesForPage(int documentId, int pageNumber) => (select(notes)
        ..where((n) => n.documentId.equals(documentId) & n.pageNumber.equals(pageNumber))
        ..orderBy([(n) => OrderingTerm(expression: n.createdAt)]))
      .watch();

  Future<int> insertNote(NotesCompanion entry) => into(notes).insert(entry);

  Future<int> updateNote(int id, String content) =>
      (update(notes)..where((n) => n.id.equals(id))).write(
        NotesCompanion(content: Value(content), updatedAt: Value(DateTime.now())),
      );

  Future<int> deleteNote(int id) => (delete(notes)..where((n) => n.id.equals(id))).go();

  Stream<int> watchNoteCount(int documentId) => _countFor(notes, documentId);

  // --- highlights ------------------------------------------------------------------------------

  Stream<List<Highlight>> watchHighlights(int documentId) => (select(highlights)
        ..where((h) => h.documentId.equals(documentId))
        ..orderBy([
          (h) => OrderingTerm(expression: h.pageNumber),
          (h) => OrderingTerm(expression: h.startIndex),
        ]))
      .watch();

  Future<List<Highlight>> highlightsForPage(int documentId, int pageNumber) =>
      (select(highlights)
            ..where((h) => h.documentId.equals(documentId) & h.pageNumber.equals(pageNumber)))
          .get();

  Future<int> insertHighlight(HighlightsCompanion entry) => into(highlights).insert(entry);

  Future<int> deleteHighlight(int id) =>
      (delete(highlights)..where((h) => h.id.equals(id))).go();

  Stream<int> watchHighlightCount(int documentId) => _countFor(highlights, documentId);

  // --- shared ----------------------------------------------------------------------------------

  Stream<int> _countFor(TableInfo<Table, dynamic> table, int documentId) {
    final documentColumn = table.columnsByName['document_id']! as GeneratedColumn<int>;
    final idColumn = table.columnsByName['id']! as GeneratedColumn<int>;
    final count = idColumn.count();
    final query = selectOnly(table)
      ..addColumns([count])
      ..where(documentColumn.equals(documentId));
    return query.map((row) => row.read(count) ?? 0).watchSingle();
  }
}
