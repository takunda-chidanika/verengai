import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:verengai/data/db/app_database.dart';
import 'package:verengai/data/repositories/annotation_repository.dart';
import 'package:verengai/data/repositories/document_repository.dart';
import 'package:verengai/data/repositories/folder_repository.dart';
import 'package:verengai/domain/models/highlight_rects.dart';
import 'package:verengai/domain/services/metadata_backup.dart';

void main() {
  late Directory workspace;

  AppDatabase openDatabase() => AppDatabase.forTesting(NativeDatabase.memory());

  MetadataBackup backupFor(AppDatabase db) => MetadataBackup(
        database: db,
        documents: DocumentRepository(db),
        annotations: AnnotationRepository(db),
        outputDirectory: workspace,
      );

  Future<int> seed(AppDatabase db, {String hash = 'hash-1'}) async {
    final documents = DocumentRepository(db);
    final inbox = await FolderRepository(db).inboxId();
    final id = await documents.create(
      DocumentsCompanion.insert(
        title: 'Strategy and Innovation',
        fileName: 'strategy.pdf',
        filePath: '/tmp/$hash.pdf',
        fileHash: hash,
        fileSizeBytes: 1,
        folderId: inbox,
        totalPages: const Value(73),
      ),
    );
    return id;
  }

  setUp(() => workspace = Directory.systemTemp.createTempSync('verengai-backup'));
  tearDown(() => workspace.deleteSync(recursive: true));

  test('carries progress and annotations across to a fresh library', () async {
    final source = openDatabase();
    final id = await seed(source);
    final annotations = AnnotationRepository(source);

    await annotations.toggleBookmark(id, 12, title: 'Introduction');
    await annotations.addNote(id, 47, 'Important argument for my literature review.');
    await annotations.addHighlight(
      documentId: id,
      pageNumber: 47,
      startIndex: 100,
      endIndex: 120,
      selectedText: 'innovation framework',
      rects: const [PageRect(72, 640, 523, 626)],
      colour: 0xFFFFE066,
    );
    await source.documentDao.updateFields(id, const DocumentsCompanion(currentPage: Value(47)));

    final file = await backupFor(source).export();
    await source.close();

    // A new device: the same PDF has been re-imported, so it has a different path but the same
    // contents, which is what the restore matches on.
    final target = openDatabase();
    final restoredId = await seed(target);
    await target.documentDao.updateFields(
      restoredId,
      const DocumentsCompanion(filePath: Value('/somewhere/else/strategy.pdf')),
    );

    final result = await backupFor(target).import(file);

    expect(result.matched, 1);
    expect(result.failed, isFalse);
    expect((await DocumentRepository(target).findById(restoredId))!.currentPage, 47);

    final targetAnnotations = AnnotationRepository(target);
    expect(await targetAnnotations.watchBookmarks(restoredId).first, hasLength(1));
    expect((await targetAnnotations.watchNotes(restoredId).first).single.content,
        'Important argument for my literature review.');
    expect((await targetAnnotations.watchHighlights(restoredId).first).single.rects,
        const [PageRect(72, 640, 523, 626)]);

    await target.close();
  });

  test('restoring twice does not duplicate anything', () async {
    final db = openDatabase();
    final id = await seed(db);
    final annotations = AnnotationRepository(db);
    await annotations.toggleBookmark(id, 12);
    await annotations.addNote(id, 5, 'A note');

    final backup = backupFor(db);
    final file = await backup.export();

    await backup.import(file);
    await backup.import(file);

    expect(await annotations.watchBookmarks(id).first, hasLength(1));
    expect(await annotations.watchNotes(id).first, hasLength(1));
    await db.close();
  });

  test('a document not in the library is skipped, not invented', () async {
    final source = openDatabase();
    await seed(source, hash: 'only-on-the-old-device');
    final file = await backupFor(source).export();
    await source.close();

    final target = openDatabase();
    final result = await backupFor(target).import(file);

    expect(result.matched, 0);
    expect(result.skipped, 1);
    expect(await DocumentRepository(target).all(), isEmpty);
    await target.close();
  });

  test('a stale backup never drags progress backwards', () async {
    final db = openDatabase();
    final id = await seed(db);
    final backup = backupFor(db);

    await db.documentDao.updateFields(id, const DocumentsCompanion(currentPage: Value(20)));
    final file = await backup.export();

    // The reader has got further since the backup was taken.
    await db.documentDao.updateFields(id, const DocumentsCompanion(currentPage: Value(60)));
    await backup.import(file);

    expect((await DocumentRepository(db).findById(id))!.currentPage, 60);
    await db.close();
  });

  test('a file that is not a backup is rejected rather than half-applied', () async {
    final db = openDatabase();
    final rubbish = File('${workspace.path}/notes.json')..writeAsStringSync('{"hello":"world"}');

    final result = await backupFor(db).import(rubbish);

    expect(result.failed, isTrue);
    await db.close();
  });
}
