import 'package:drift/drift.dart';

import 'package:verengai/domain/models/stats_summary.dart';
import 'package:verengai/data/db/app_database.dart';
import 'package:verengai/data/db/tables/documents.dart';
import 'package:verengai/data/db/tables/reading_sessions.dart';

part 'session_dao.g.dart';

@DriftAccessor(tables: [ReadingSessions, Documents])
class SessionDao extends DatabaseAccessor<AppDatabase> with _$SessionDaoMixin {
  SessionDao(super.db);

  Future<int> startSession(ReadingSessionsCompanion entry) =>
      into(readingSessions).insert(entry);

  Future<int> updateSession(int id, ReadingSessionsCompanion changes) =>
      (update(readingSessions)..where((s) => s.id.equals(id))).write(changes);

  /// Closes sessions left open by a crash or a kill.
  ///
  /// The end time is derived from the accumulated active seconds rather than "now", so a session
  /// abandoned three days ago does not report three days of reading.
  /// Every session for one document, for the backup.
  Future<List<ReadingSession>> sessionsForDocument(int documentId) =>
      (select(readingSessions)..where((s) => s.documentId.equals(documentId))).get();

  Future<int> closeOrphanedSessions() async {
    final orphans = await (select(readingSessions)..where((s) => s.endedAt.isNull())).get();
    for (final session in orphans) {
      await (update(readingSessions)..where((s) => s.id.equals(session.id))).write(
        ReadingSessionsCompanion(
          endedAt: Value(session.startedAt.add(Duration(seconds: session.activeSeconds))),
        ),
      );
    }
    return orphans.length;
  }

  Future<int> activeSecondsBetween(DateTime from, DateTime to) async {
    final total = readingSessions.activeSeconds.sum();
    final query = selectOnly(readingSessions)
      ..addColumns([total])
      ..where(readingSessions.startedAt.isBetweenValues(from, to));
    final row = await query.getSingle();
    return row.read(total) ?? 0;
  }

  Future<int> pagesReadBetween(DateTime from, DateTime to) async {
    final total = readingSessions.pagesRead.sum();
    final query = selectOnly(readingSessions)
      ..addColumns([total])
      ..where(readingSessions.startedAt.isBetweenValues(from, to));
    final row = await query.getSingle();
    return row.read(total) ?? 0;
  }

  Future<int> totalSecondsForDocument(int documentId) async {
    final total = readingSessions.activeSeconds.sum();
    final query = selectOnly(readingSessions)
      ..addColumns([total])
      ..where(readingSessions.documentId.equals(documentId));
    final row = await query.getSingle();
    return row.read(total) ?? 0;
  }

  /// The local dates on which the user genuinely read, newest first.
  ///
  /// A day only counts past a minute of active reading, so opening a document by accident does not
  /// prop up a streak. Grouping happens in SQL because drift stores timestamps as Unix seconds and
  /// SQLite can bucket them into local dates far more cheaply than Dart can.
  Future<List<DateTime>> readingDays({int minimumSeconds = 60}) async {
    final rows = await customSelect(
      "SELECT date(started_at, 'unixepoch', 'localtime') AS day "
      'FROM reading_sessions '
      'GROUP BY day HAVING SUM(active_seconds) >= ? '
      'ORDER BY day DESC',
      variables: [Variable<int>(minimumSeconds)],
      readsFrom: {readingSessions},
    ).get();
    return rows.map((row) => DateTime.parse(row.read<String>('day'))).toList(growable: false);
  }

  /// The reading history, newest first, paired with each document's title.
  Stream<List<HistoryEntry>> watchHistory({int limit = 200}) {
    final query = select(readingSessions).join([
      innerJoin(documents, documents.id.equalsExp(readingSessions.documentId)),
    ])
      ..orderBy([OrderingTerm(expression: readingSessions.startedAt, mode: OrderingMode.desc)])
      ..limit(limit);

    return query.watch().map(
          (rows) => rows.map((row) {
            final session = row.readTable(readingSessions);
            final document = row.readTable(documents);
            return HistoryEntry(
              documentId: document.id,
              title: document.title,
              startedAt: session.startedAt,
              activeSeconds: session.activeSeconds,
              endPage: session.endPage,
            );
          }).toList(growable: false),
        );
  }
}
