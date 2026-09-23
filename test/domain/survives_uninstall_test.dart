import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:verengai/data/db/app_database.dart';
import 'package:verengai/data/files/library_storage.dart';
import 'package:verengai/data/repositories/annotation_repository.dart';
import 'package:verengai/data/repositories/document_repository.dart';
import 'package:verengai/data/repositories/folder_repository.dart';
import 'package:verengai/domain/models/enums.dart';
import 'package:verengai/domain/services/library_sync.dart';
import 'package:verengai/domain/services/metadata_backup.dart';

/// Uninstalling Android removes the app's private storage, and the database is in it. The PDFs are
/// not - they live in a folder the user owns - so the work built up around them travels beside
/// them and is matched back by content when the app returns.
///
/// This walks that whole journey: use the app, uninstall it, install it again.
void main() {
  late Directory folder;

  setUp(() => folder = Directory.systemTemp.createTempSync('verengai-reinstall'));
  tearDown(() => folder.deleteSync(recursive: true));

  /// A fresh install pointed at the same folder on disk.
  ({AppDatabase db, LibraryStorage storage, LibrarySync sync, MetadataBackup backup}) install() {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    final storage = LibraryStorage(rootOverride: folder);
    final documents = DocumentRepository(db);
    final folders = FolderRepository(db);
    return (
      db: db,
      storage: storage,
      sync: LibrarySync(
        storage: storage,
        documents: documents,
        folders: folders,
        database: db,
      ),
      backup: MetadataBackup(
        database: db,
        documents: documents,
        annotations: AnnotationRepository(db),
      ),
    );
  }

  test('a reinstall gets the reading history back', () async {
    // --- the first install ------------------------------------------------------------------
    final first = install();
    File(p.join(folder.path, 'Inbox'))
      ..createSync(recursive: false)
      ..deleteSync();
    Directory(p.join(folder.path, 'Inbox')).createSync(recursive: true);
    File(p.join(folder.path, 'Inbox', 'Strategy.pdf')).writeAsStringSync('the same bytes');

    await first.sync.scan();
    final document = (await DocumentRepository(first.db).all()).single;

    // Read it, mark it up, and give it a name of its own.
    final annotations = AnnotationRepository(first.db);
    await annotations.toggleBookmark(document.id, 12, title: 'Introduction');
    await annotations.addNote(document.id, 47, 'Important for my literature review.');
    await first.db.documentDao.updateFields(
      document.id,
      DocumentsCompanion(
        title: const Value('Porter on Strategy'),
        currentPage: const Value(47),
        status: const Value(DocumentStatus.reading),
        isFavourite: const Value(true),
      ),
    );
    await first.db.sessionDao.startSession(
      ReadingSessionsCompanion.insert(
        documentId: document.id,
        startedAt: DateTime(2026, 9, 20, 18, 42),
        endedAt: Value(DateTime(2026, 9, 20, 19, 10)),
        activeSeconds: const Value(1680),
        startPage: 1,
        endPage: 47,
        pagesRead: const Value(46),
      ),
    );

    // Leaving the app writes the copy that outlives it.
    await first.backup.saveToLibrary(first.storage);
    await first.db.close();

    // --- uninstall --------------------------------------------------------------------------
    // The database goes with the app. The folder does not.
    expect(
      File(p.join(folder.path, MetadataBackup.libraryFileName)).existsSync(),
      isTrue,
      reason: 'the copy has to be in the folder, not in app storage',
    );
    expect(File(p.join(folder.path, 'Inbox', 'Strategy.pdf')).existsSync(), isTrue);

    // --- the reinstall ----------------------------------------------------------------------
    final second = install();
    await second.sync.scan();
    final restored = await second.backup.restoreFromLibrary(second.storage);

    expect(restored.matched, 1);

    final back = (await DocumentRepository(second.db).all()).single;
    expect(back.title, 'Porter on Strategy', reason: 'the name the reader gave it');
    expect(back.currentPage, 47, reason: 'where they had got to');
    expect(back.status, DocumentStatus.reading);
    expect(back.isFavourite, isTrue);

    expect((await annotationsOf(second.db, back.id)).bookmarks, hasLength(1));
    expect((await annotationsOf(second.db, back.id)).notes.single.content,
        'Important for my literature review.');

    final sessions = await second.db.sessionDao.sessionsForDocument(back.id);
    expect(sessions, hasLength(1), reason: 'the reading history, and with it the statistics');
    expect(sessions.single.activeSeconds, 1680);
    expect(sessions.single.startedAt, DateTime(2026, 9, 20, 18, 42));

    await second.db.close();
  });

  test('restoring twice does not double the reading time', () async {
    final first = install();
    Directory(p.join(folder.path, 'Inbox')).createSync(recursive: true);
    File(p.join(folder.path, 'Inbox', 'Strategy.pdf')).writeAsStringSync('bytes');
    await first.sync.scan();
    final document = (await DocumentRepository(first.db).all()).single;

    await first.db.sessionDao.startSession(
      ReadingSessionsCompanion.insert(
        documentId: document.id,
        startedAt: DateTime(2026, 9, 20, 18, 42),
        startPage: 1,
        endPage: 10,
        activeSeconds: const Value(600),
      ),
    );
    await first.backup.saveToLibrary(first.storage);
    await first.db.close();

    final second = install();
    await second.sync.scan();
    await second.backup.restoreFromLibrary(second.storage);
    await second.backup.restoreFromLibrary(second.storage);

    final back = (await DocumentRepository(second.db).all()).single;
    final sessions = await second.db.sessionDao.sessionsForDocument(back.id);

    expect(sessions, hasLength(1), reason: 'a session is identified by when it started');
    await second.db.close();
  });

  test('a fresh install with no backup file is simply empty', () async {
    final fresh = install();
    Directory(p.join(folder.path, 'Inbox')).createSync(recursive: true);
    File(p.join(folder.path, 'Inbox', 'New.pdf')).writeAsStringSync('bytes');

    await fresh.sync.scan();
    final result = await fresh.backup.restoreFromLibrary(fresh.storage);

    expect(result.failed, isFalse);
    expect(result.matched, 0);
    expect(await DocumentRepository(fresh.db).all(), hasLength(1));
    await fresh.db.close();
  });

  test('the backup file is never mistaken for a document', () async {
    final fresh = install();
    Directory(p.join(folder.path, 'Inbox')).createSync(recursive: true);
    await fresh.backup.saveToLibrary(fresh.storage);

    await fresh.sync.scan();

    expect(await DocumentRepository(fresh.db).all(), isEmpty);
    await fresh.db.close();
  });
}

Future<({List<Bookmark> bookmarks, List<Note> notes})> annotationsOf(
  AppDatabase db,
  int documentId,
) async {
  final annotations = AnnotationRepository(db);
  return (
    bookmarks: await annotations.watchBookmarks(documentId).first,
    notes: await annotations.watchNotes(documentId).first,
  );
}
