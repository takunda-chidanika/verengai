import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'package:verengai/data/db/app_database.dart';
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

  /// Writes a backup file and returns it, ready to hand to the share sheet.
  Future<File> export() async {
    final all = await documents.all();
    final entries = <Map<String, Object?>>[];

    for (final document in all) {
      final bookmarks = await annotations.watchBookmarks(document.id).first;
      final notes = await annotations.watchNotes(document.id).first;
      final highlights = await annotations.watchHighlights(document.id).first;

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
      });
    }

    final payload = {
      'format': _formatVersion,
      'exportedAt': DateTime.now().toIso8601String(),
      'documents': entries,
    };

    final directory = _outputDirectory ?? await getTemporaryDirectory();
    final stamp = DateTime.now().toIso8601String().split('T').first;
    final file = File(p.join(directory.path, 'verengai-backup-$stamp.json'));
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
      });
    }

    return BackupRestoreResult(matched: matched, skipped: skipped, failed: false);
  }

  Future<void> _restoreProgress(Document document, Map<Object?, Object?> entry) async {
    final currentPage = entry['currentPage'];
    final maxReached = entry['maxPageReached'];

    await database.documentDao.updateFields(
      document.id,
      DocumentsCompanion(
        // Only ever moves progress forwards. A stale backup should not drag a reader who has since
        // got further back to where they were.
        currentPage: currentPage is int && currentPage > document.currentPage
            ? Value(currentPage)
            : const Value.absent(),
        maxPageReached: maxReached is int && maxReached > document.maxPageReached
            ? Value(maxReached)
            : const Value.absent(),
        isFavourite:
            entry['isFavourite'] == true ? const Value(true) : const Value.absent(),
        updatedAt: Value(DateTime.now()),
      ),
    );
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
