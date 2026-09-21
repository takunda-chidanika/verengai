import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:verengai/data/db/app_database.dart';
import 'package:verengai/data/providers.dart';

final documentProvider = StreamProvider.autoDispose.family<Document?, int>(
  (ref, id) => ref.watch(documentRepositoryProvider).watchById(id),
);

final bookmarkCountProvider = StreamProvider.autoDispose.family<int, int>(
  (ref, documentId) =>
      ref.watch(annotationRepositoryProvider).watchBookmarkCount(documentId),
);

final noteCountProvider = StreamProvider.autoDispose.family<int, int>(
  (ref, documentId) => ref.watch(annotationRepositoryProvider).watchNoteCount(documentId),
);

final highlightCountProvider = StreamProvider.autoDispose.family<int, int>(
  (ref, documentId) =>
      ref.watch(annotationRepositoryProvider).watchHighlightCount(documentId),
);

final documentBookmarksProvider = StreamProvider.autoDispose.family<List<Bookmark>, int>(
  (ref, documentId) => ref.watch(annotationRepositoryProvider).watchBookmarks(documentId),
);

final documentNotesProvider = StreamProvider.autoDispose.family<List<Note>, int>(
  (ref, documentId) => ref.watch(annotationRepositoryProvider).watchNotes(documentId),
);

final documentHighlightsProvider = StreamProvider.autoDispose.family<List<Highlight>, int>(
  (ref, documentId) => ref.watch(annotationRepositoryProvider).watchHighlights(documentId),
);

/// Total time spent in this document, for the details screen.
final documentReadingSecondsProvider = FutureProvider.autoDispose.family<int, int>(
  (ref, documentId) =>
      ref.watch(sessionRepositoryProvider).totalSecondsForDocument(documentId),
);

/// The folder a document sits in, or null at the library root.
final documentFolderProvider = StreamProvider.autoDispose.family<Folder?, int?>(
  (ref, folderId) => folderId == null
      ? Stream.value(null)
      : ref.watch(folderRepositoryProvider).watchById(folderId),
);
