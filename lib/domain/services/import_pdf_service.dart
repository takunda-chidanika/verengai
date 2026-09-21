import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:path/path.dart' as p;
import 'package:pdfrx/pdfrx.dart';

import 'package:verengai/data/db/app_database.dart';
import 'package:verengai/data/files/library_storage.dart';
import 'package:verengai/data/repositories/document_repository.dart';
import 'package:verengai/data/repositories/folder_repository.dart';

/// What happened when a file was brought into the library.
sealed class ImportResult {
  const ImportResult();
}

/// The document was added.
class ImportAdded extends ImportResult {
  const ImportAdded(this.documentId, this.title);

  final int documentId;
  final String title;
}

/// The same file is already in the library, so the existing entry is offered instead.
///
/// Receiving the same paper twice - once by email, once from a supervisor - is ordinary, and
/// silently creating a second copy would be worse than saying so.
class ImportDuplicate extends ImportResult {
  const ImportDuplicate(this.documentId, this.title);

  final int documentId;
  final String title;
}

/// The file could not be added.
class ImportFailed extends ImportResult {
  const ImportFailed(this.reason);

  final String reason;
}

/// Brings a PDF into the library.
///
/// The order matters: hash first so a duplicate costs nothing, copy second, and only then try to
/// open it. Validating by actually opening the file is the one check that catches a truncated
/// download or a `.pdf` that is really an HTML error page, and a file that fails it is removed again
/// rather than left as an orphan on disk.
class ImportPdfService {
  ImportPdfService({
    required this.storage,
    required this.documents,
    required this.folders,
  });

  final LibraryStorage storage;
  final DocumentRepository documents;
  final FolderRepository folders;

  Future<ImportResult> importFile(
    File source, {
    required int folderId,
    String? displayName,
  }) async {
    if (!source.existsSync()) {
      return const ImportFailed('That file is no longer available.');
    }

    final String hash;
    try {
      hash = await storage.hashOf(source);
    } on FileSystemException catch (error) {
      return ImportFailed('That file could not be read: ${error.message}');
    }

    final existing = await documents.findByHash(hash);
    if (existing != null) {
      return ImportDuplicate(existing.id, existing.title);
    }

    // Validated before anything moves. Under the old model a failure here deleted a copy the app
    // had just made; now the file belongs to the user, and a truncated download must not cost them
    // the original.
    final int pageCount;
    try {
      pageCount = await _readPageCount(source.path);
    } catch (error) {
      return ImportFailed(_describe(error));
    }

    final fileName = displayName ?? p.basename(source.path);

    final StoredPdf stored;
    try {
      final destination = await folders.directoryFor(folderId, storage);
      stored = await storage.moveIn(source, destination, name: fileName);
    } on StorageUnavailable catch (error) {
      return ImportFailed(error.message);
    } on FileSystemException catch (error) {
      return ImportFailed('That file could not be moved: ${error.message}');
    }

    final id = await documents.create(
      DocumentsCompanion.insert(
        title: _titleFrom(fileName),
        fileName: p.basename(stored.path),
        filePath: stored.path,
        fileHash: stored.hash,
        fileSizeBytes: stored.sizeBytes,
        folderId: folderId,
        totalPages: Value(pageCount),
      ),
    );

    return ImportAdded(id, _titleFrom(fileName));
  }

  Future<int> _readPageCount(String path) async {
    // Opened without a password provider: an encrypted document is a legitimate import, but the
    // password belongs at reading time, not in the middle of a file picker.
    final document = await PdfDocument.openFile(path);
    try {
      return document.pages.length;
    } finally {
      await document.dispose();
    }
  }

  /// Drops the extension - "Strategy and Innovation" reads better than "Strategy and Innovation.pdf"
  /// in a library list. The original file name is kept on the row for sharing.
  static String _titleFrom(String fileName) {
    final withoutExtension = p.basenameWithoutExtension(fileName).trim();
    return withoutExtension.isEmpty ? fileName : withoutExtension;
  }

  static String _describe(Object error) {
    final text = error.toString().toLowerCase();
    if (text.contains('password') || text.contains('encrypt')) {
      return 'That PDF is password protected and could not be read.';
    }
    if (text.contains('format') || text.contains('corrupt') || text.contains('invalid')) {
      return 'That file is not a readable PDF.';
    }
    return 'That PDF could not be opened.';
  }
}
