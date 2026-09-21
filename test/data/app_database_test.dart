// drift exports SQL helpers called isNull/isNotNull, which collide with the matchers of the same
// name. The matchers are what a test file wants.
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:verengai/data/db/app_database.dart';
import 'package:verengai/domain/models/enums.dart';
import 'package:verengai/domain/models/highlight_rects.dart';
import 'package:verengai/domain/models/library_query.dart';

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase.forTesting(NativeDatabase.memory()));
  tearDown(() => db.close());

  Future<int> insertDocument({
    String title = 'Strategy and Innovation',
    String hash = 'hash-1',
    int? folderId,
    DocumentStatus status = DocumentStatus.unread,
    int totalPages = 73,
    int currentPage = 1,
    bool favourite = false,
  }) async {
    final id = await db.documentDao.insertDocument(
      DocumentsCompanion.insert(
        title: title,
        fileName: '$title.pdf',
        filePath: '/tmp/$hash.pdf',
        fileHash: hash,
        fileSizeBytes: 1024,
        folderId: Value(folderId),
        status: Value(status),
        totalPages: Value(totalPages),
        currentPage: Value(currentPage),
        isFavourite: Value(favourite),
      ),
    );
    await db.documentDao
        .upsertSettings(DocumentSettingsCompanion.insert(documentId: Value(id)));
    return id;
  }

  test('creates the schema and round-trips a document', () async {
    final id = await insertDocument();
    final stored = await db.documentDao.findById(id);

    expect(stored, isNotNull);
    expect(stored!.title, 'Strategy and Innovation');
    expect(stored.status, DocumentStatus.unread);
    expect(stored.totalPages, 73);
  });

  test('a duplicate file hash is rejected', () async {
    await insertDocument(hash: 'same');
    expect(
      () => insertDocument(title: 'Another', hash: 'same'),
      throwsA(isA<SqliteException>()),
    );
  });

  test('deleting a document cascades to everything hanging off it', () async {
    final id = await insertDocument();
    await db.annotationDao
        .insertBookmark(BookmarksCompanion.insert(documentId: id, pageNumber: 12));
    await db.annotationDao.insertNote(
      NotesCompanion.insert(documentId: id, pageNumber: 12, content: 'Worth citing'),
    );
    await db.annotationDao.insertHighlight(
      HighlightsCompanion.insert(
        documentId: id,
        pageNumber: 12,
        startIndex: 0,
        endIndex: 9,
        selectedText: 'innovation',
        rects: const [PageRect(10, 100, 200, 80)],
        colour: 0xFFFFE066,
      ),
    );
    await db.sessionDao.startSession(
      ReadingSessionsCompanion.insert(
        documentId: id,
        startedAt: DateTime.now(),
        startPage: 1,
        endPage: 4,
      ),
    );

    await db.documentDao.deleteDocument(id);

    expect(await db.documentDao.findSettings(id), isNull);
    expect(await db.select(db.bookmarks).get(), isEmpty);
    expect(await db.select(db.notes).get(), isEmpty);
    expect(await db.select(db.highlights).get(), isEmpty);
    expect(await db.select(db.readingSessions).get(), isEmpty);
  });

  test('deleting a folder keeps its documents and moves them to the root', () async {
    final folderId = await db.folderDao.insertFolder(FoldersCompanion.insert(name: 'MTech'));
    final documentId = await insertDocument(folderId: folderId);

    await db.folderDao.deleteFolder(folderId);

    final stored = await db.documentDao.findById(documentId);
    expect(stored, isNotNull, reason: 'deleting a shelf must not burn the books on it');
    expect(stored!.folderId, isNull);
  });

  test('nested folders cascade when their parent goes', () async {
    final parent = await db.folderDao.insertFolder(FoldersCompanion.insert(name: 'MTech'));
    await db.folderDao.insertFolder(
      FoldersCompanion.insert(name: 'Strategy', parentId: Value(parent)),
    );

    await db.folderDao.deleteFolder(parent);

    expect(await db.folderDao.allFolders(), isEmpty);
  });

  test('highlight rectangles survive the round trip through SQL', () async {
    final id = await insertDocument();
    const rects = [PageRect(10, 100, 200, 80), PageRect(10, 78, 150, 58)];
    await db.annotationDao.insertHighlight(
      HighlightsCompanion.insert(
        documentId: id,
        pageNumber: 7,
        startIndex: 4,
        endIndex: 40,
        selectedText: 'a selection spanning two lines',
        rects: rects,
        colour: 0xFFA7E8A0,
      ),
    );

    final stored = await db.annotationDao.highlightsForPage(id, 7);
    expect(stored.single.rects, rects);
    expect(stored.single.style, HighlightStyle.highlight);
  });

  group('library shelves', () {
    setUp(() async {
      await insertDocument(title: 'Beta', hash: 'b', status: DocumentStatus.reading, currentPage: 40);
      await insertDocument(title: 'alpha', hash: 'a', status: DocumentStatus.unread);
      await insertDocument(
        title: 'Gamma',
        hash: 'g',
        status: DocumentStatus.completed,
        currentPage: 73,
        favourite: true,
      );
    });

    test('filters by status', () async {
      final reading = await db.documentDao
          .watchLibrary(const LibraryQuery(filter: LibraryFilter.reading))
          .first;
      expect(reading.map((d) => d.title), ['Beta']);
    });

    test('filters by favourite', () async {
      final favourites = await db.documentDao
          .watchLibrary(const LibraryQuery(filter: LibraryFilter.favourites))
          .first;
      expect(favourites.map((d) => d.title), ['Gamma']);
    });

    test('sorts by name without regard to case', () async {
      final byName = await db.documentDao
          .watchLibrary(const LibraryQuery(sort: LibrarySort.name))
          .first;
      expect(byName.map((d) => d.title), ['alpha', 'Beta', 'Gamma']);
    });

    test('sorts by progress, furthest first', () async {
      final byProgress = await db.documentDao
          .watchLibrary(const LibraryQuery(sort: LibrarySort.progress))
          .first;
      expect(byProgress.first.title, 'Gamma');
      expect(byProgress.last.title, 'alpha');
    });

    test('search matches the title', () async {
      final found =
          await db.documentDao.watchLibrary(const LibraryQuery(search: 'amm')).first;
      expect(found.map((d) => d.title), ['Gamma']);
    });
  });
}
