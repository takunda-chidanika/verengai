import 'package:drift/drift.dart';

import 'package:verengai/data/db/tables/documents.dart';

/// One stretch of reading, used for the statistics in BRD section 24.
///
/// [activeSeconds] is not `endedAt - startedAt`: it excludes time when the app was backgrounded, the
/// screen was locked, or the user simply stopped interacting. A book left open on the desk overnight
/// should not report twelve hours of reading.
///
/// A null [endedAt] means the session is either live or was orphaned by a crash. Orphans are closed
/// at the next launch using the accumulated time.
@DataClassName('ReadingSession')
@TableIndex(name: 'idx_sessions_document', columns: {#documentId})
@TableIndex(name: 'idx_sessions_started', columns: {#startedAt})
class ReadingSessions extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get documentId =>
      integer().references(Documents, #id, onDelete: KeyAction.cascade)();
  DateTimeColumn get startedAt => dateTime()();
  DateTimeColumn get endedAt => dateTime().nullable()();
  IntColumn get activeSeconds => integer().withDefault(const Constant(0))();
  IntColumn get startPage => integer()();
  IntColumn get endPage => integer()();

  /// Distinct pages the reader actually dwelled on, not pages scrolled past.
  IntColumn get pagesRead => integer().withDefault(const Constant(0))();
}
