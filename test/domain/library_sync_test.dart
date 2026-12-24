import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:verengai/data/db/app_database.dart';
import 'package:verengai/data/files/library_storage.dart';
import 'package:verengai/data/repositories/document_repository.dart';
import 'package:verengai/data/repositories/folder_repository.dart';
import 'package:verengai/domain/services/library_sync.dart';

void main() {
  late Directory workspace;
  late AppDatabase db;
  late LibraryStorage storage;
  late LibrarySync sync;
  late DocumentRepository documents;

  setUp(() {
    workspace = Directory.systemTemp.createTempSync('verengai-sync');
    db = AppDatabase.forTesting(NativeDatabase.memory());
    storage = LibraryStorage(rootOverride: workspace);
    documents = DocumentRepository(db);
    sync = LibrarySync(
      storage: storage,
      documents: documents,
      folders: FolderRepository(db),
      database: db,
    );
  });

  tearDown(() async {
    await sync.dispose();
    await db.close();
    workspace.deleteSync(recursive: true);
  });

  /// Writes a PDF straight into the folder, as a file manager would.
  File drop(String relativePath, [String contents = 'pdf bytes']) {
    final file = File(p.join(workspace.path, relativePath));
    file.parent.createSync(recursive: true);
    return file..writeAsStringSync(contents);
  }

  test('adopts a PDF dropped into the folder', () async {
    drop(p.join('Inbox', 'Porter.pdf'));

    final result = await sync.scan();

    expect(result.added, 1);
    final all = await documents.all();
    expect(all.single.title, 'Porter');
    expect(all.single.fileName, 'Porter.pdf');
  });

  test('adopts a folder the user made themselves', () async {
    drop(p.join('Business', 'Strategy', 'Porter.pdf'));

    final result = await sync.scan();

    expect(result.foldersAdopted, greaterThanOrEqualTo(2));
    final folders = await db.folderDao.allFolders();
    expect(folders.map((f) => f.name), containsAll(['Business', 'Strategy']));

    // And the document is filed into the folder it actually sits in.
    final document = (await documents.all()).single;
    final strategy = folders.firstWhere((f) => f.name == 'Strategy');
    expect(document.folderId, strategy.id);
  });

  test('files a loose PDF at the top level into the Inbox', () async {
    // Every document lives in a directory, so this cannot be left floating.
    drop('Loose.pdf');

    await sync.scan();

    final inbox = await db.folderDao.findSystemFolder();
    expect((await documents.all()).single.folderId, inbox!.id);
  });

  test('ignores anything that is not a PDF', () async {
    drop('notes.txt', 'mine');
    drop(p.join('Inbox', 'cover.jpg'), 'mine');

    final result = await sync.scan();

    expect(result.added, 0);
    expect(await documents.all(), isEmpty);
    expect(File(p.join(workspace.path, 'notes.txt')).existsSync(), isTrue);
  });

  test('recognises a moved file by its contents rather than losing it', () async {
    drop(p.join('Inbox', 'Porter.pdf'), 'the same bytes');
    await sync.scan();
    final before = (await documents.all()).single;

    // Moved with a file manager, and renamed on the way.
    File(p.join(workspace.path, 'Inbox', 'Porter.pdf'))
        .renameSync(p.join(workspace.path, 'Inbox', 'Porter 2008.pdf'));

    final result = await sync.scan();

    expect(result.moved, 1);
    expect(result.added, 0, reason: 'a moved file is not a new one');
    final after = (await documents.all()).single;
    expect(after.id, before.id, reason: 'the row survives, so notes and progress survive');
    expect(after.filePath, endsWith('Porter 2008.pdf'));
  });

  test('marks a deleted file missing rather than deleting the row', () async {
    drop(p.join('Inbox', 'Porter.pdf'));
    await sync.scan();
    final document = (await documents.all()).single;

    File(document.filePath).deleteSync();
    final result = await sync.scan();

    expect(result.missing, 1);
    final after = await documents.findById(document.id);
    expect(after, isNotNull, reason: 'the notes and reading position are worth more than the row');
    expect(after!.missingSince, isNotNull);
  });

  test('restores a document when its file comes back', () async {
    drop(p.join('Inbox', 'Porter.pdf'), 'unchanged bytes');
    await sync.scan();
    final document = (await documents.all()).single;

    File(document.filePath).deleteSync();
    await sync.scan();
    expect((await documents.findById(document.id))!.missingSince, isNotNull);

    drop(p.join('Inbox', 'Porter.pdf'), 'unchanged bytes');
    final result = await sync.scan();

    expect(result.restored, 1);
    expect((await documents.findById(document.id))!.missingSince, isNull);
  });

  test('a second scan with nothing changed does nothing', () async {
    drop(p.join('Inbox', 'Porter.pdf'));
    await sync.scan();

    final result = await sync.scan();

    expect(result.isEmpty, isTrue);
    expect(await documents.all(), hasLength(1));
  });

  test('brings documents across from the old app-private storage', () async {
    // A document imported before the library moved out of the app's own storage.
    final legacy = Directory.systemTemp.createTempSync('verengai-old');
    final file = File(p.join(legacy.path, 'Porter.pdf'))..writeAsStringSync('old bytes');
    final inbox = await FolderRepository(db).inboxId();
    await documents.create(
      DocumentsCompanion.insert(
        title: 'Porter',
        fileName: 'Porter.pdf',
        filePath: file.path,
        fileHash: 'legacy-hash',
        fileSizeBytes: 9,
        folderId: inbox,
      ),
    );

    final moved = await sync.relocateLegacy();

    expect(moved, 1);
    final after = (await documents.all()).single;
    expect(after.filePath, startsWith(workspace.path), reason: 'it now lives where the user can see it');
    expect(file.existsSync(), isFalse, reason: 'one copy only');
    legacy.deleteSync(recursive: true);
  });

  test('leaves a legacy document alone when its file has already gone', () async {
    final inbox = await FolderRepository(db).inboxId();
    await documents.create(
      DocumentsCompanion.insert(
        title: 'Vanished',
        fileName: 'Vanished.pdf',
        filePath: '/data/nowhere/Vanished.pdf',
        fileHash: 'gone',
        fileSizeBytes: 1,
        folderId: inbox,
      ),
    );

    expect(await sync.relocateLegacy(), 0);
    expect(await documents.all(), hasLength(1), reason: 'the row and its notes survive');
  });

  test('does not duplicate the Inbox folder on repeated scans', () async {
    drop(p.join('Inbox', 'Porter.pdf'));
    await sync.scan();
    await sync.scan();

    final inboxes = (await db.folderDao.allFolders()).where((f) => f.name == 'Inbox');
    expect(inboxes, hasLength(1));
  });
}
