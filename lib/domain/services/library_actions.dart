import 'package:share_plus/share_plus.dart';

import 'package:verengai/data/db/app_database.dart';
import 'package:verengai/data/files/library_storage.dart';
import 'package:verengai/data/repositories/document_repository.dart';

/// Actions on a document that touch more than the database.
///
/// Deleting and sharing both need the row *and* the file, and a repository has no business knowing
/// about the filesystem, so the pairing lives here.
class LibraryActions {
  LibraryActions({required this.documents, required this.storage});

  final DocumentRepository documents;
  final LibraryStorage storage;

  /// Removes the document and the file behind it.
  ///
  /// The row goes first: annotations and sessions cascade with it, so a failure deleting the file
  /// leaves an orphaned file rather than a library entry pointing at nothing. The orphan is
  /// recoverable, a dangling entry is not.
  Future<void> delete(Document document) async {
    await documents.delete(document.id);
    await storage.delete(document.filePath);
  }

  /// Hands the original PDF to the system share sheet.
  ///
  /// Shares the file under its original name rather than the stored SHA-256 filename, which would
  /// otherwise arrive in someone's inbox as a 64-character hex string.
  Future<void> share(Document document) async {
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(document.filePath, mimeType: 'application/pdf')],
        fileNameOverrides: [document.fileName],
        subject: document.title,
      ),
    );
  }
}
