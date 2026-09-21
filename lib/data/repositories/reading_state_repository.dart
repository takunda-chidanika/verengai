import 'package:drift/drift.dart';

import 'package:verengai/domain/models/enums.dart';
import 'package:verengai/domain/models/reading_snapshot.dart';
import 'package:verengai/data/db/app_database.dart';

/// Persists where the reader was and how they had the page set up.
///
/// This is the mechanism behind BRD section 15, the requirement the whole product is built around:
/// close the app, come back days later, and carry on from the exact same place.
class ReadingStateRepository {
  ReadingStateRepository(this._db);

  final AppDatabase _db;

  /// Writes a position.
  ///
  /// Position, progress and status move together in one transaction. Splitting them would let a
  /// crash between two writes leave a document claiming page 200 of 150, or sitting on the Unread
  /// shelf with a saved scroll offset.
  Future<void> save(ReadingSnapshot snapshot) => _db.transaction(() async {
        final now = DateTime.now();

        await _db.documentDao.updateSettings(
          snapshot.documentId,
          DocumentSettingsCompanion(
            zoomRelative: Value(snapshot.zoomRelative),
            pageOffsetX: Value(snapshot.pageOffsetX),
            pageOffsetY: Value(snapshot.pageOffsetY),
            updatedAt: Value(now),
          ),
        );

        final document = await _db.documentDao.findById(snapshot.documentId);
        if (document == null) return;

        final page = snapshot.pageNumber;
        final total = document.totalPages;
        final reachedEnd = total > 0 && page >= total;

        // A document already marked completed stays completed. Re-opening a finished book to check
        // a reference should not quietly move it back onto the Reading shelf; only an explicit
        // "Mark as unread" does that.
        final status = switch (document.status) {
          DocumentStatus.completed => DocumentStatus.completed,
          _ when reachedEnd => DocumentStatus.completed,
          _ => DocumentStatus.reading,
        };

        await _db.documentDao.updateFields(
          snapshot.documentId,
          DocumentsCompanion(
            currentPage: Value(page),
            maxPageReached: Value(
              page > document.maxPageReached ? page : document.maxPageReached,
            ),
            status: Value(status),
            completedAt: status == DocumentStatus.completed
                ? Value(document.completedAt ?? now)
                : const Value.absent(),
            lastOpenedAt: Value(now),
            updatedAt: Value(now),
          ),
        );
      });

  /// Reads back a stored position, or null when the document has never been opened.
  Future<ReadingSnapshot?> load(int documentId) async {
    final settings = await _db.documentDao.findSettings(documentId);
    final document = await _db.documentDao.findById(documentId);
    if (settings == null || document == null) return null;
    return ReadingSnapshot(
      documentId: documentId,
      pageNumber: document.currentPage,
      pageOffsetX: settings.pageOffsetX,
      pageOffsetY: settings.pageOffsetY,
      zoomRelative: settings.zoomRelative,
    );
  }

  /// Records that a document was opened, without disturbing its position.
  Future<void> touchOpened(int documentId) => _db.documentDao.updateFields(
        documentId,
        DocumentsCompanion(lastOpenedAt: Value(DateTime.now())),
      );

  // --- reading preferences ---------------------------------------------------------------------
  // Settings are written the moment the user changes them rather than on the scroll debounce: they
  // are deliberate choices, not the incidental by-product of a finger moving.

  Future<void> setTheme(int documentId, ReaderThemeMode? theme) =>
      _db.documentDao.updateSettings(
        documentId,
        DocumentSettingsCompanion(theme: Value(theme), updatedAt: Value(DateTime.now())),
      );

  Future<void> setInvertPages(int documentId, bool invert) => _db.documentDao.updateSettings(
        documentId,
        DocumentSettingsCompanion(
          invertPages: Value(invert),
          updatedAt: Value(DateTime.now()),
        ),
      );

  Future<void> setPageMode(int documentId, PageMode mode) => _db.documentDao.updateSettings(
        documentId,
        DocumentSettingsCompanion(pageMode: Value(mode), updatedAt: Value(DateTime.now())),
      );

  Future<void> setReadingDirection(int documentId, ReadingDirection direction) =>
      _db.documentDao.updateSettings(
        documentId,
        DocumentSettingsCompanion(
          readingDirection: Value(direction),
          updatedAt: Value(DateTime.now()),
        ),
      );

  Future<void> setBrightness(int documentId, double? brightness) =>
      _db.documentDao.updateSettings(
        documentId,
        DocumentSettingsCompanion(
          brightness: Value(brightness),
          updatedAt: Value(DateTime.now()),
        ),
      );

  Future<void> setOrientation(int documentId, OrientationLock lock) =>
      _db.documentDao.updateSettings(
        documentId,
        DocumentSettingsCompanion(orientation: Value(lock), updatedAt: Value(DateTime.now())),
      );
}
