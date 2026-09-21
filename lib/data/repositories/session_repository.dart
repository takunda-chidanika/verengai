import 'package:drift/drift.dart';

import 'package:verengai/domain/models/stats_summary.dart';
import 'package:verengai/data/db/app_database.dart';

class SessionRepository {
  SessionRepository(this._db);

  final AppDatabase _db;

  Future<int> start({required int documentId, required int startPage}) =>
      _db.sessionDao.startSession(
        ReadingSessionsCompanion.insert(
          documentId: documentId,
          startedAt: DateTime.now(),
          startPage: startPage,
          endPage: startPage,
        ),
      );

  Future<void> accumulate({
    required int sessionId,
    required int activeSeconds,
    required int endPage,
    required int pagesRead,
  }) =>
      _db.sessionDao.updateSession(
        sessionId,
        ReadingSessionsCompanion(
          activeSeconds: Value(activeSeconds),
          endPage: Value(endPage),
          pagesRead: Value(pagesRead),
        ),
      );

  Future<void> close({
    required int sessionId,
    required int activeSeconds,
    required int endPage,
    required int pagesRead,
  }) =>
      _db.sessionDao.updateSession(
        sessionId,
        ReadingSessionsCompanion(
          endedAt: Value(DateTime.now()),
          activeSeconds: Value(activeSeconds),
          endPage: Value(endPage),
          pagesRead: Value(pagesRead),
        ),
      );

  Future<int> closeOrphans() => _db.sessionDao.closeOrphanedSessions();

  Future<int> activeSecondsBetween(DateTime from, DateTime to) =>
      _db.sessionDao.activeSecondsBetween(from, to);

  Future<int> pagesReadBetween(DateTime from, DateTime to) =>
      _db.sessionDao.pagesReadBetween(from, to);

  Future<int> totalSecondsForDocument(int documentId) =>
      _db.sessionDao.totalSecondsForDocument(documentId);

  Future<List<DateTime>> readingDays() => _db.sessionDao.readingDays();

  Stream<List<HistoryEntry>> watchHistory({int limit = 200}) =>
      _db.sessionDao.watchHistory(limit: limit);
}
