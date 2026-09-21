import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:verengai/data/db/app_database.dart';
import 'package:verengai/data/repositories/folder_repository.dart';
import 'package:verengai/data/repositories/session_repository.dart';
import 'package:verengai/domain/services/reading_session_tracker.dart';

void main() {
  late AppDatabase db;
  late SessionRepository repository;
  late DateTime now;
  late int documentId;

  ReadingSessionTracker build() => ReadingSessionTracker(
        repository: repository,
        documentId: documentId,
        clock: () => now,
      );

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    repository = SessionRepository(db);
    now = DateTime(2026, 9, 20, 10);
    final inbox = await FolderRepository(db).inboxId();
    documentId = await db.documentDao.insertDocument(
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

  test('counts time while the reader is present', () async {
    final tracker = build();
    await tracker.start(page: 1);

    now = now.add(const Duration(minutes: 2));
    tracker.touch();

    expect(tracker.accumulatedSeconds, 120);
    await tracker.stop();
  });

  test('excludes time in the background', () async {
    final tracker = build();
    await tracker.start(page: 1);

    now = now.add(const Duration(minutes: 2));
    tracker.touch();
    tracker.pause();

    // A minute with the app backgrounded or the screen locked.
    now = now.add(const Duration(minutes: 1));
    expect(tracker.accumulatedSeconds, 120, reason: 'the pocket is not reading');

    tracker.resume();
    now = now.add(const Duration(minutes: 1));
    tracker.touch();

    expect(tracker.accumulatedSeconds, 180);
    await tracker.stop();
  });

  test('stops counting once the reader goes idle, but keeps what came before', () async {
    final tracker = build();
    await tracker.start(page: 1);

    now = now.add(const Duration(minutes: 2));
    tracker.touch();

    // Phone put down mid-page, still in the foreground, for well past the idle timeout.
    now = now.add(const Duration(minutes: 30));

    expect(
      tracker.accumulatedSeconds,
      120,
      reason: 'the two minutes of real reading survive, the half hour does not',
    );
    await tracker.stop();
  });

  test('resumes after idle without back-dating the gap', () async {
    final tracker = build();
    await tracker.start(page: 1);

    now = now.add(const Duration(minutes: 1));
    tracker.touch();
    now = now.add(const Duration(minutes: 30));

    // Picking the book back up starts the clock again from now.
    tracker.pause();
    tracker.resume();
    now = now.add(const Duration(minutes: 1));
    tracker.touch();

    expect(tracker.accumulatedSeconds, 120);
    await tracker.stop();
  });

  test('a page has to be dwelled on before it counts', () async {
    final tracker = build();
    await tracker.start(page: 1);

    // Scrolling straight through, faster than the dwell time.
    for (var page = 2; page <= 40; page++) {
      tracker.onPageChanged(page);
    }

    expect(tracker.pagesRead, 0, reason: 'flicking past a page is not reading it');

    // Settling on page 40.
    await Future<void>.delayed(const Duration(milliseconds: 1700));
    expect(tracker.pagesRead, 1);

    await tracker.stop();
  });

  test('writes the final figures when it closes', () async {
    final tracker = build();
    await tracker.start(page: 5);

    now = now.add(const Duration(minutes: 3));
    tracker.touch();
    tracker.onPageChanged(11);
    await tracker.stop();

    final session = (await db.select(db.readingSessions).get()).single;
    expect(session.activeSeconds, 180);
    expect(session.startPage, 5);
    expect(session.endPage, 11);
    expect(session.endedAt, isNotNull);
  });

  test('a session orphaned by a crash is closed from its accumulated time', () async {
    await db.sessionDao.startSession(
      ReadingSessionsCompanion.insert(
        documentId: documentId,
        startedAt: DateTime(2026, 9, 17, 9),
        startPage: 1,
        endPage: 12,
        activeSeconds: const Value(600),
      ),
    );

    await repository.closeOrphans();

    final session = (await db.select(db.readingSessions).get()).single;
    expect(session.endedAt, DateTime(2026, 9, 17, 9, 10),
        reason: 'ten minutes after it started, not three days later');
  });
}
