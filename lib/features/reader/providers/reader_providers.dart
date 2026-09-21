import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:verengai/data/db/app_database.dart';
import 'package:verengai/data/providers.dart';

/// Identifies one page of one document, for the page-scoped providers below.
typedef PageRef = ({int documentId, int pageNumber});

/// The document being read.
///
/// A stream rather than a one-off read, so a rename or a progress change made elsewhere reaches the
/// reader's title bar without a reload.
final readerDocumentProvider = StreamProvider.autoDispose.family<Document?, int>(
  (ref, documentId) => ref.watch(documentRepositoryProvider).watchById(documentId),
);

/// The document's own reading preferences.
final readerSettingsProvider = StreamProvider.autoDispose.family<DocumentSetting?, int>(
  (ref, documentId) => ref.watch(documentRepositoryProvider).watchSettings(documentId),
);

/// Whether the given page carries a bookmark, so the toolbar icon reflects it live.
final pageBookmarkProvider = StreamProvider.autoDispose.family<Bookmark?, PageRef>(
  (ref, page) => ref
      .watch(annotationRepositoryProvider)
      .watchBookmark(page.documentId, page.pageNumber),
);

/// Notes on the current page, which put the dot on the page indicator.
final pageNotesProvider = StreamProvider.autoDispose.family<List<Note>, PageRef>(
  (ref, page) => ref
      .watch(annotationRepositoryProvider)
      .watchNotesForPage(page.documentId, page.pageNumber),
);
