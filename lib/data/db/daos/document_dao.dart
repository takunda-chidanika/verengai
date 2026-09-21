import 'package:drift/drift.dart';

import 'package:verengai/domain/models/enums.dart';
import 'package:verengai/domain/models/library_query.dart';
import 'package:verengai/data/db/app_database.dart';
import 'package:verengai/data/db/tables/document_settings.dart';
import 'package:verengai/data/db/tables/documents.dart';

part 'document_dao.g.dart';

/// Reading progress as SQL, so the library can sort by it without loading every row.
final _progressExpression = CustomExpression<double>(
  'CASE WHEN total_pages > 0 THEN CAST(current_page AS REAL) / total_pages ELSE 0.0 END',
);

/// Case-insensitive title ordering. SQLite's default collation is byte order, which would file
/// "apple" after "Zebra".
final _titleNoCase = CustomExpression<String>('title COLLATE NOCASE');

@DriftAccessor(tables: [Documents, DocumentSettings])
class DocumentDao extends DatabaseAccessor<AppDatabase> with _$DocumentDaoMixin {
  DocumentDao(super.db);

  /// The library shelf described by [query].
  Stream<List<Document>> watchLibrary(LibraryQuery query) {
    final statement = select(documents);

    switch (query.filter) {
      case LibraryFilter.all:
        break;
      case LibraryFilter.reading:
        statement.where((d) => d.status.equalsValue(DocumentStatus.reading));
      case LibraryFilter.unread:
        statement.where((d) => d.status.equalsValue(DocumentStatus.unread));
      case LibraryFilter.completed:
        statement.where((d) => d.status.equalsValue(DocumentStatus.completed));
      case LibraryFilter.favourites:
        statement.where((d) => d.isFavourite.equals(true));
    }

    if (query.scopedToFolder) {
      final folderId = query.folderId;
      statement.where(
        (d) => folderId == null ? d.folderId.isNull() : d.folderId.equals(folderId),
      );
    }

    final term = query.search.trim();
    if (term.isNotEmpty) {
      final pattern = '%${term.replaceAll('%', r'\%').replaceAll('_', r'\_')}%';
      statement.where((d) => d.title.like(pattern) | d.fileName.like(pattern));
    }

    statement.orderBy([
      switch (query.sort) {
        // Never-opened documents have a null timestamp; without this they would sort to the top of
        // "recently opened", which is the opposite of what the shelf means.
        LibrarySort.recentlyOpened => (d) => OrderingTerm(
              expression: d.lastOpenedAt,
              mode: OrderingMode.desc,
              nulls: NullsOrder.last,
            ),
        LibrarySort.recentlyAdded => (d) =>
            OrderingTerm(expression: d.createdAt, mode: OrderingMode.desc),
        LibrarySort.name => (d) => OrderingTerm(expression: _titleNoCase),
        LibrarySort.progress => (d) =>
            OrderingTerm(expression: _progressExpression, mode: OrderingMode.desc),
        // "Last read" tracks when reading state last changed, which is not the same as when the
        // document was last opened - opening and immediately backing out does not count.
        LibrarySort.lastRead => (d) =>
            OrderingTerm(expression: d.updatedAt, mode: OrderingMode.desc),
      },
    ]);

    return statement.watch();
  }

  Stream<Document?> watchById(int id) =>
      (select(documents)..where((d) => d.id.equals(id))).watchSingleOrNull();

  Future<Document?> findById(int id) =>
      (select(documents)..where((d) => d.id.equals(id))).getSingleOrNull();

  Future<Document?> findByHash(String hash) =>
      (select(documents)..where((d) => d.fileHash.equals(hash))).getSingleOrNull();

  Future<List<Document>> allDocuments() => select(documents).get();

  /// Documents the user is part way through, most recent first - the Continue Reading rail.
  Stream<List<Document>> watchContinueReading({int limit = 5}) =>
      (select(documents)
            ..where((d) => d.status.equalsValue(DocumentStatus.reading))
            ..orderBy([
              (d) => OrderingTerm(
                    expression: d.lastOpenedAt,
                    mode: OrderingMode.desc,
                    nulls: NullsOrder.last,
                  ),
            ])
            ..limit(limit))
          .watch();

  /// Anything opened recently, whatever its status.
  Stream<List<Document>> watchRecent({int limit = 10}) =>
      (select(documents)
            ..where((d) => d.lastOpenedAt.isNotNull())
            ..orderBy([
              (d) => OrderingTerm(expression: d.lastOpenedAt, mode: OrderingMode.desc),
            ])
            ..limit(limit))
          .watch();

  Stream<int> watchCountForFolder(int folderId) {
    final count = documents.id.count();
    final query = selectOnly(documents)
      ..addColumns([count])
      ..where(documents.folderId.equals(folderId));
    return query.map((row) => row.read(count) ?? 0).watchSingle();
  }

  Future<int> insertDocument(DocumentsCompanion entry) =>
      into(documents).insert(entry);

  Future<bool> updateDocument(Document document) => update(documents).replace(document);

  Future<int> updateFields(int id, DocumentsCompanion changes) =>
      (update(documents)..where((d) => d.id.equals(id))).write(changes);

  Future<List<Document>> documentsInFolder(int folderId) =>
      (select(documents)..where((d) => d.folderId.equals(folderId))).get();

  /// Repoints every document in one folder at another.
  Future<int> moveFolderContents(int fromFolderId, int toFolderId) =>
      (update(documents)..where((d) => d.folderId.equals(fromFolderId))).write(
        DocumentsCompanion(folderId: Value(toFolderId), updatedAt: Value(DateTime.now())),
      );

  Future<int> deleteDocument(int id) =>
      (delete(documents)..where((d) => d.id.equals(id))).go();

  // --- per-document settings -------------------------------------------------------------------

  Stream<DocumentSetting?> watchSettings(int documentId) =>
      (select(documentSettings)..where((s) => s.documentId.equals(documentId)))
          .watchSingleOrNull();

  Future<DocumentSetting?> findSettings(int documentId) =>
      (select(documentSettings)..where((s) => s.documentId.equals(documentId)))
          .getSingleOrNull();

  Future<void> upsertSettings(DocumentSettingsCompanion entry) =>
      into(documentSettings).insertOnConflictUpdate(entry);

  Future<int> updateSettings(int documentId, DocumentSettingsCompanion changes) =>
      (update(documentSettings)..where((s) => s.documentId.equals(documentId)))
          .write(changes);

  /// Documents finished within a window, for the statistics screen.
  Future<int> countCompletedBetween(DateTime from, DateTime to) async {
    final count = documents.id.count();
    final query = selectOnly(documents)
      ..addColumns([count])
      ..where(documents.completedAt.isBetweenValues(from, to));
    final row = await query.getSingle();
    return row.read(count) ?? 0;
  }
}
