import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:verengai/data/db/app_database.dart';
import 'package:verengai/data/repositories/document_repository.dart';
import 'package:verengai/data/repositories/folder_repository.dart';
import 'package:verengai/data/repositories/reading_state_repository.dart';
import 'package:verengai/domain/models/enums.dart';
import 'package:verengai/domain/models/reading_snapshot.dart';

void main() {
  late AppDatabase db;
  late ReadingStateRepository reading;
  late DocumentRepository documents;
  late int id;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    reading = ReadingStateRepository(db);
    documents = DocumentRepository(db);
    final inbox = await FolderRepository(db).inboxId();
    id = await documents.create(
      DocumentsCompanion.insert(
        title: 'Strategy and Innovation',
        fileName: 'strategy.pdf',
        filePath: '/tmp/strategy.pdf',
        fileHash: 'hash',
        fileSizeBytes: 1,
        folderId: inbox,
        totalPages: const Value(73),
      ),
    );
  });

  tearDown(() => db.close());

  ReadingSnapshot at(int page, {double offsetY = 0, double zoom = 1}) => ReadingSnapshot(
        documentId: id,
        pageNumber: page,
        pageOffsetX: 0,
        pageOffsetY: offsetY,
        zoomRelative: zoom,
      );

  Future<Document> reload() async => (await documents.findById(id))!;

  test('position, progress and status move together', () async {
    await reading.save(at(47, offsetY: 0.34, zoom: 1.25));

    final document = await reload();
    final settings = (await documents.findSettings(id))!;

    expect(document.currentPage, 47);
    expect(document.status, DocumentStatus.reading);
    expect(document.lastOpenedAt, isNotNull);
    expect(settings.pageOffsetY, closeTo(0.34, 0.0001));
    expect(settings.zoomRelative, closeTo(1.25, 0.0001));
  });

  test('reaching the last page completes the document', () async {
    await reading.save(at(73));

    final document = await reload();
    expect(document.status, DocumentStatus.completed);
    expect(document.completedAt, isNotNull);
  });

  test('reopening a finished book does not put it back on the Reading shelf', () async {
    await reading.save(at(73));
    final finishedAt = (await reload()).completedAt;

    // Going back to check a reference.
    await reading.save(at(12));

    final document = await reload();
    expect(document.status, DocumentStatus.completed);
    expect(document.completedAt, finishedAt, reason: 'the original completion date stands');
    expect(document.currentPage, 12, reason: 'but the position still follows the reader');
  });

  test('marking unread resets the position as well as the status', () async {
    await reading.save(at(47, offsetY: 0.5));
    await documents.markUnread(id);

    final document = await reload();
    final settings = (await documents.findSettings(id))!;

    expect(document.status, DocumentStatus.unread);
    expect(document.currentPage, 1);
    expect(document.completedAt, isNull);
    expect(settings.pageOffsetY, 0, reason: '"start again" has to mean it');
  });

  test('the furthest page reached never goes backwards', () async {
    await reading.save(at(60));
    await reading.save(at(12));

    expect((await reload()).maxPageReached, 60);
  });

  test('a stored position reads back as it was written', () async {
    await reading.save(at(47, offsetY: 0.34, zoom: 1.25));

    final restored = await reading.load(id);

    expect(restored, at(47, offsetY: 0.34, zoom: 1.25));
  });

  test('reading settings are kept per document', () async {
    final other = await documents.create(
      DocumentsCompanion.insert(
        title: 'Research Methods',
        fileName: 'methods.pdf',
        filePath: '/tmp/methods.pdf',
        fileHash: 'hash-2',
        fileSizeBytes: 1,
        folderId: await FolderRepository(db).inboxId(),
        totalPages: const Value(87),
      ),
    );

    await reading.setTheme(id, ReaderThemeMode.sepia);
    await reading.setTheme(other, ReaderThemeMode.dark);

    expect((await documents.findSettings(id))!.theme, ReaderThemeMode.sepia);
    expect((await documents.findSettings(other))!.theme, ReaderThemeMode.dark);
  });
}
