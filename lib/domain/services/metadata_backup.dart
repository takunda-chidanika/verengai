import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'package:verengai/data/db/app_database.dart';
import 'package:verengai/data/files/library_storage.dart';
import 'package:verengai/data/repositories/annotation_repository.dart';
import 'package:verengai/data/repositories/document_repository.dart';
import 'package:verengai/domain/models/enums.dart';
import 'package:verengai/domain/models/highlight_rects.dart';

/// Exports and restores everything the user has built up around their documents.
///
/// The PDFs themselves are not included - they are the user's own files, often large, and they
/// already exist wherever they came from. What cannot be recovered from anywhere else is the work
/// laid on top of them: where they had got to, what they marked, what they wrote.
///
/// Documents are matched back by SHA-256 rather than by file path or title, so a restore lands
/// correctly even though the files have been re-imported and live under different paths. A document
/// in the backup that is not in the library is skipped rather than invented.
class MetadataBackup {
  MetadataBackup({
    required this.database,
    required this.documents,
    required this.annotations,
    this._outputDirectory,
  });

  final AppDatabase database;
  final DocumentRepository documents;
  final AnnotationRepository annotations;

  /// Where the export file is written. Overridden in tests, which have no platform channels.
  final Directory? _outputDirectory;

  static const _formatVersion = 1;

  /// The copy kept inside the Verengai folder.
  ///
  /// The PDFs already survive uninstalling, because they live in shared storage. The database does
  /// not - it sits in the app's private storage, which Android deletes. So everything the reader
  /// built up around those files travels beside them instead: progress, bookmarks, notes,
  /// highlights and the reading history, matched back by content when the app is installed again.
  ///
  /// The leading dot keeps it out of the way in a file manager, and the folder scan ignores
  /// anything that is not a PDF, so it is never mistaken for a document.
  static const libraryFileName = '.verengai-library.json';

  /// Writes the copy that survives an uninstall.
  Future<void> saveToLibrary(LibraryStorage storage) async {
    try {
      final root = await storage.root();
      await export(to: File(p.join(root.path, libraryFileName)));
    } on StorageUnavailable {
      // No folder to write into yet.
    } on FileSystemException {
      // Out of space, or the card was pulled. The database is still the live copy.
    }
  }

  /// Restores from the copy in the Verengai folder, if there is one.
  ///
  /// Run after the folder scan, not before: the scan is what recreates the documents from the files
  /// on disk, and this matches onto them by content. With no documents to match, there would be
  /// nothing to restore onto.
  Future<BackupRestoreResult> restoreFromLibrary(LibraryStorage storage) async {
    try {
      final root = await storage.root();
      final file = File(p.join(root.path, libraryFileName));
      if (!file.existsSync()) {
        return const BackupRestoreResult(matched: 0, skipped: 0, failed: false);
      }
      return await import(file);
    } on StorageUnavailable {
      return const BackupRestoreResult(matched: 0, skipped: 0, failed: false);
    }
  }

  /// Writes a backup file and returns it, ready to hand to the share sheet.
  ///
  /// [to] overrides the destination, which is how the copy kept in the Verengai folder is written.
  Future<File> export({File? to}) async {
    final all = await documents.all();
    final entries = <Map<String, Object?>>[];

    for (final document in all) {
      final bookmarks = await annotations.watchBookmarks(document.id).first;
      final notes = await annotations.watchNotes(document.id).first;
      final highlights = await annotations.watchHighlights(document.id).first;
      final sessions = await database.sessionDao.sessionsForDocument(document.id);

      entries.add({
        'hash': document.fileHash,
        'title': document.title,
        'fileName': document.fileName,
        'status': document.status.name,
        'isFavourite': document.isFavourite,
        'totalPages': document.totalPages,
        'currentPage': document.currentPage,
        'maxPageReached': document.maxPageReached,
        'lastOpenedAt': document.lastOpenedAt?.toIso8601String(),
        'completedAt': document.completedAt?.toIso8601String(),
        'bookmarks': [
          for (final b in bookmarks)
            {'page': b.pageNumber, 'title': b.title, 'createdAt': b.createdAt.toIso8601String()},
        ],
        'notes': [
          for (final n in notes)
            {
              'page': n.pageNumber,
              'content': n.content,
              'createdAt': n.createdAt.toIso8601String(),
              'updatedAt': n.updatedAt.toIso8601String(),
            },
        ],
        'highlights': [
          for (final h in highlights)
            {
              'page': h.pageNumber,
              'startIndex': h.startIndex,
              'endIndex': h.endIndex,
              'selectedText': h.selectedText,
              'rects': HighlightRects.encode(h.rects),
              'colour': h.colour,
              'style': h.style.name,
              'createdAt': h.createdAt.toIso8601String(),
            },
        ],
        // Without these the reading history, the statistics and the streak all reset, which is
        // most of what someone means when they say they want their history back.
        'sessions': [
          for (final session in sessions)
            {
              'startedAt': session.startedAt.toIso8601String(),
              'endedAt': session.endedAt?.toIso8601String(),
              'activeSeconds': session.activeSeconds,
              'startPage': session.startPage,
              'endPage': session.endPage,
              'pagesRead': session.pagesRead,
            },
        ],
      });
    }

    final payload = {
      'format': _formatVersion,
      'exportedAt': DateTime.now().toIso8601String(),
      'documents': entries,
    };

    final File file;
    if (to != null) {
      file = to;
    } else {
      final directory = _outputDirectory ?? await getTemporaryDirectory();
      final stamp = DateTime.now().toIso8601String().split('T').first;
      file = File(p.join(directory.path, 'verengai-backup-$stamp.json'));
    }
    await file.writeAsString(const JsonEncoder.withIndent('  ').convert(payload));
    return file;
  }

  /// Restores from a backup file, returning how many documents were matched.
  ///
  /// Annotations are added rather than replaced, and existing ones are left alone, so importing the
  /// same backup twice does not wipe work done since it was taken.
  Future<BackupRestoreResult> import(File file) async {
    final raw = jsonDecode(await file.readAsString());
    if (raw is! Map || raw['documents'] is! List) {
      return const BackupRestoreResult(matched: 0, skipped: 0, failed: true);
    }

    var matched = 0;
    var skipped = 0;

    for (final entry in (raw['documents'] as List).whereType<Map>()) {
      final hash = entry['hash'];
      if (hash is! String) continue;

      final document = await documents.findByHash(hash);
      if (document == null) {
        skipped++;
        continue;
      }
      matched++;

      await database.transaction(() async {
        await _restoreProgress(document, entry);
        await _restoreAnnotations(document.id, entry);
        await _restoreSessions(document.id, entry);
      });
    }

    return BackupRestoreResult(matched: matched, skipped: skipped, failed: false);
  }

  Future<void> _restoreProgress(Document document, Map<Object?, Object?> entry) async {
    final currentPage = entry['currentPage'];
    final maxReached = entry['maxPageReached'];
    final title = entry['title'];
    final status = entry['status'];

    // After a reinstall the document has just been re-imported from the file, so its title is the
    // file name and its status is unread. Anything the reader had changed is worth putting back -
    // but only when it is not already set, so restoring over a live library cannot undo newer work.
    final renamed = title is String &&
        title.isNotEmpty &&
        document.title != title &&
        document.status == DocumentStatus.unread;

    await database.documentDao.updateFields(
      document.id,
      DocumentsCompanion(
        title: renamed ? Value(title) : const Value.absent(),
        // Only ever moves progress forwards. A stale backup should not drag a reader who has since
        // got further back to where they were.
        currentPage: currentPage is int && currentPage > document.currentPage
            ? Value(currentPage)
            : const Value.absent(),
        maxPageReached: maxReached is int && maxReached > document.maxPageReached
            ? Value(maxReached)
            : const Value.absent(),
        status: document.status == DocumentStatus.unread && status is String
            ? Value(DocumentStatusName.parse(status))
            : const Value.absent(),
        isFavourite:
            entry['isFavourite'] == true ? const Value(true) : const Value.absent(),
        lastOpenedAt: document.lastOpenedAt == null
            ? Value(_date(entry['lastOpenedAt']))
            : const Value.absent(),
        completedAt: document.completedAt == null
            ? Value(_date(entry['completedAt']))
            : const Value.absent(),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  static DateTime? _date(Object? raw) =>
      raw is String ? DateTime.tryParse(raw) : null;

  /// Puts the reading history back.
  ///
  /// Sessions are identified by when they started, which is as close to a natural key as they have
  /// - two sessions of the same document cannot begin at the same instant. That makes restoring the
  /// same backup twice a no-op rather than a way to double your reading time.
  Future<void> _restoreSessions(int documentId, Map<Object?, Object?> entry) async {
    final existing = await database.sessionDao.sessionsForDocument(documentId);
    final known = existing.map((s) => s.startedAt.toIso8601String()).toSet();

    for (final raw in (entry['sessions'] as List? ?? const []).whereType<Map>()) {
      final startedAt = _date(raw['startedAt']);
      if (startedAt == null) continue;
      if (known.contains(startedAt.toIso8601String())) continue;

      await database.sessionDao.startSession(
        ReadingSessionsCompanion.insert(
          documentId: documentId,
          startedAt: startedAt,
          endedAt: Value(_date(raw['endedAt'])),
          activeSeconds: Value(raw['activeSeconds'] as int? ?? 0),
          startPage: raw['startPage'] as int? ?? 1,
          endPage: raw['endPage'] as int? ?? 1,
          pagesRead: Value(raw['pagesRead'] as int? ?? 0),
        ),
      );
    }
  }

  Future<void> _restoreAnnotations(int documentId, Map<Object?, Object?> entry) async {
    for (final raw in (entry['bookmarks'] as List? ?? const []).whereType<Map>()) {
      final page = raw['page'];
      if (page is! int) continue;
      final existing = await database.annotationDao.findBookmark(documentId, page);
      if (existing != null) continue;
      await database.annotationDao.insertBookmark(
        BookmarksCompanion.insert(
          documentId: documentId,
          pageNumber: page,
          title: Value(raw['title'] as String?),
        ),
      );
    }

    final existingNotes = await annotations.watchNotes(documentId).first;
    for (final raw in (entry['notes'] as List? ?? const []).whereType<Map>()) {
      final page = raw['page'];
      final content = raw['content'];
      if (page is! int || content is! String) continue;
      // Same page and same words means it is already here.
      final duplicate = existingNotes
          .any((note) => note.pageNumber == page && note.content == content);
      if (duplicate) continue;
      await annotations.addNote(documentId, page, content);
    }

    final existingHighlights = await annotations.watchHighlights(documentId).first;
    for (final raw in (entry['highlights'] as List? ?? const []).whereType<Map>()) {
      final page = raw['page'];
      final start = raw['startIndex'];
      final end = raw['endIndex'];
      final colour = raw['colour'];
      if (page is! int || start is! int || end is! int || colour is! int) continue;

      final duplicate = existingHighlights.any(
        (h) => h.pageNumber == page && h.startIndex == start && h.endIndex == end,
      );
      if (duplicate) continue;

      await annotations.addHighlight(
        documentId: documentId,
        pageNumber: page,
        startIndex: start,
        endIndex: end,
        selectedText: raw['selectedText'] as String? ?? '',
        rects: HighlightRects.decode(raw['rects'] as String? ?? ''),
        colour: colour,
        style: HighlightStyleName.parse(raw['style'] as String?),
      );
    }
  }
}

/// What a restore did.
class BackupRestoreResult {
  const BackupRestoreResult({
    required this.matched,
    required this.skipped,
    required this.failed,
  });

  /// Documents in the backup that are also in the library.
  final int matched;

  /// Documents in the backup with no matching file imported.
  final int skipped;

  final bool failed;
}
