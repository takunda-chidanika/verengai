import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:verengai/data/providers.dart';
import 'package:verengai/domain/services/import_pdf_service.dart';

final importServiceProvider = Provider<ImportPdfService>(
  (ref) => ImportPdfService(
    storage: ref.watch(libraryStorageProvider),
    documents: ref.watch(documentRepositoryProvider),
    folders: ref.watch(folderRepositoryProvider),
  ),
);

/// Drives importing, exposing whether an import is in flight so the UI can show progress.
class ImportController extends Notifier<bool> {
  @override
  bool build() => false;

  /// Opens the system picker and imports whatever is chosen.
  ///
  /// The picker is the Storage Access Framework, which hands back a readable copy without the app
  /// holding any storage permission - the reason Verengai asks for none at all.
  /// [folderId] is where the documents land - null means the library root.
  Future<List<ImportResult>> pickAndImport({int? folderId}) async {
    if (state) return const [];
    state = true;
    try {
      // Cancelling returns an empty list rather than null in file_picker 13.
      final picked = await FilePicker.pickFiles(
        dialogTitle: 'Choose PDFs',
        type: FileType.custom,
        allowedExtensions: const ['pdf'],
      );
      if (picked.isEmpty) return const [];

      final service = ref.read(importServiceProvider);
      // No folder named means unfiled, and unfiled means the Inbox - there is no longer anywhere
      // for a document to sit outside a directory.
      final destination = folderId ?? await ref.read(folderRepositoryProvider).inboxId();
      final results = <ImportResult>[];
      for (final file in picked) {
        final path = file.path;
        if (path == null) continue;
        results.add(await service.importFile(
          File(path),
          displayName: file.name,
          folderId: destination,
        ));
      }
      return results;
    } finally {
      state = false;
    }
  }

  /// Imports a file handed over by another app through the share sheet.
  Future<ImportResult> importIncoming(
    String path, {
    String? displayName,
    int? folderId,
  }) async {
    state = true;
    try {
      final destination = folderId ?? await ref.read(folderRepositoryProvider).inboxId();
      return await ref
          .read(importServiceProvider)
          .importFile(File(path), displayName: displayName, folderId: destination);
    } finally {
      state = false;
    }
  }
}

final importControllerProvider =
    NotifierProvider<ImportController, bool>(ImportController.new);
