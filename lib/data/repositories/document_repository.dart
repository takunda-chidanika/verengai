import 'package:drift/drift.dart';

import 'package:verengai/domain/models/enums.dart';
import 'package:verengai/domain/models/library_query.dart';
import 'package:verengai/data/db/app_database.dart';

/// Documents and their per-document settings.
class DocumentRepository {
  DocumentRepository(this._db);

  final AppDatabase _db;

  Stream<List<Document>> watchLibrary(LibraryQuery query) => _db.documentDao.watchLibrary(query);

  Stream<List<Document>> watchContinueReading({int limit = 5}) =>
      _db.documentDao.watchContinueReading(limit: limit);

  Stream<List<Document>> watchRecent({int limit = 10}) =>
      _db.documentDao.watchRecent(limit: limit);

  Stream<Document?> watchById(int id) => _db.documentDao.watchById(id);

  Future<Document?> findById(int id) => _db.documentDao.findById(id);

  Future<Document?> findByHash(String hash) => _db.documentDao.findByHash(hash);

  Future<List<Document>> all() => _db.documentDao.allDocuments();

  Stream<DocumentSetting?> watchSettings(int documentId) =>
      _db.documentDao.watchSettings(documentId);

  Future<DocumentSetting?> findSettings(int documentId) =>
      _db.documentDao.findSettings(documentId);

  /// Creates the document and its settings row together, so a document can never exist without the
  /// settings the reader expects to find.
  Future<int> create(DocumentsCompanion entry) => _db.transaction(() async {
        final id = await _db.documentDao.insertDocument(entry);
        await _db.documentDao
            .upsertSettings(DocumentSettingsCompanion.insert(documentId: Value(id)));
        return id;
      });

  Future<void> rename(int id, String title) => _db.documentDao.updateFields(
        id,
        DocumentsCompanion(title: Value(title), updatedAt: Value(DateTime.now())),
      );

  Future<void> moveToFolder(int id, int? folderId) => _db.documentDao.updateFields(
        id,
        DocumentsCompanion(folderId: Value(folderId), updatedAt: Value(DateTime.now())),
      );

  Future<void> setFavourite(int id, bool value) => _db.documentDao.updateFields(
        id,
        DocumentsCompanion(isFavourite: Value(value), updatedAt: Value(DateTime.now())),
      );

  /// Marks a document finished by hand, which the reader's own progress tracking will not undo.
  Future<void> markCompleted(int id) => _db.documentDao.updateFields(
        id,
        DocumentsCompanion(
          status: const Value(DocumentStatus.completed),
          completedAt: Value(DateTime.now()),
          updatedAt: Value(DateTime.now()),
        ),
      );

  /// Resets a document to unread, including its position - "start again" has to mean it.
  Future<void> markUnread(int id) => _db.transaction(() async {
        await _db.documentDao.updateFields(
          id,
          DocumentsCompanion(
            status: const Value(DocumentStatus.unread),
            currentPage: const Value(1),
            maxPageReached: const Value(1),
            completedAt: const Value(null),
            updatedAt: Value(DateTime.now()),
          ),
        );
        await _db.documentDao.updateSettings(
          id,
          const DocumentSettingsCompanion(
            pageOffsetX: Value(0),
            pageOffsetY: Value(0),
          ),
        );
      });

  Future<void> setTotalPages(int id, int totalPages) => _db.documentDao.updateFields(
        id,
        DocumentsCompanion(totalPages: Value(totalPages), updatedAt: Value(DateTime.now())),
      );

  /// Deletes the row. Annotations and sessions cascade; the file itself is removed by the caller,
  /// which owns the file store.
  Future<void> delete(int id) => _db.documentDao.deleteDocument(id);

  Future<int> countCompletedBetween(DateTime from, DateTime to) =>
      _db.documentDao.countCompletedBetween(from, to);
}
