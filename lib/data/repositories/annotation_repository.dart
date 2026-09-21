import 'package:drift/drift.dart';

import 'package:verengai/domain/models/enums.dart';
import 'package:verengai/domain/models/highlight_rects.dart';
import 'package:verengai/data/db/app_database.dart';

class AnnotationRepository {
  AnnotationRepository(this._db);

  final AppDatabase _db;

  // --- bookmarks -------------------------------------------------------------------------------

  Stream<List<Bookmark>> watchBookmarks(int documentId) =>
      _db.annotationDao.watchBookmarks(documentId);

  Stream<Bookmark?> watchBookmark(int documentId, int pageNumber) =>
      _db.annotationDao.watchBookmark(documentId, pageNumber);

  Stream<int> watchBookmarkCount(int documentId) =>
      _db.annotationDao.watchBookmarkCount(documentId);

  /// Adds or removes the bookmark for a page, returning true when one now exists.
  Future<bool> toggleBookmark(int documentId, int pageNumber, {String? title}) async {
    final existing = await _db.annotationDao.findBookmark(documentId, pageNumber);
    if (existing != null) {
      await _db.annotationDao.deleteBookmark(existing.id);
      return false;
    }
    await _db.annotationDao.insertBookmark(
      BookmarksCompanion.insert(
        documentId: documentId,
        pageNumber: pageNumber,
        title: Value(title),
      ),
    );
    return true;
  }

  Future<void> renameBookmark(int id, String? title) =>
      _db.annotationDao.renameBookmark(id, title);

  Future<void> deleteBookmark(int id) => _db.annotationDao.deleteBookmark(id);

  // --- notes -----------------------------------------------------------------------------------

  Stream<List<Note>> watchNotes(int documentId) => _db.annotationDao.watchNotes(documentId);

  Stream<List<Note>> watchNotesForPage(int documentId, int pageNumber) =>
      _db.annotationDao.watchNotesForPage(documentId, pageNumber);

  Stream<int> watchNoteCount(int documentId) => _db.annotationDao.watchNoteCount(documentId);

  Future<int> addNote(int documentId, int pageNumber, String content) =>
      _db.annotationDao.insertNote(
        NotesCompanion.insert(
          documentId: documentId,
          pageNumber: pageNumber,
          content: content,
        ),
      );

  Future<void> updateNote(int id, String content) => _db.annotationDao.updateNote(id, content);

  Future<void> deleteNote(int id) => _db.annotationDao.deleteNote(id);

  // --- highlights ------------------------------------------------------------------------------

  Stream<List<Highlight>> watchHighlights(int documentId) =>
      _db.annotationDao.watchHighlights(documentId);

  Stream<int> watchHighlightCount(int documentId) =>
      _db.annotationDao.watchHighlightCount(documentId);

  Future<List<Highlight>> highlightsForPage(int documentId, int pageNumber) =>
      _db.annotationDao.highlightsForPage(documentId, pageNumber);

  Future<int> addHighlight({
    required int documentId,
    required int pageNumber,
    required int startIndex,
    required int endIndex,
    required String selectedText,
    required List<PageRect> rects,
    required int colour,
    HighlightStyle style = HighlightStyle.highlight,
  }) =>
      _db.annotationDao.insertHighlight(
        HighlightsCompanion.insert(
          documentId: documentId,
          pageNumber: pageNumber,
          startIndex: startIndex,
          endIndex: endIndex,
          selectedText: selectedText,
          rects: rects,
          colour: colour,
          style: Value(style),
        ),
      );

  Future<void> deleteHighlight(int id) => _db.annotationDao.deleteHighlight(id);
}
