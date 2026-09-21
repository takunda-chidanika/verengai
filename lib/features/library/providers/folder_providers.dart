import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:verengai/data/db/app_database.dart';
import 'package:verengai/data/providers.dart';
import 'package:verengai/domain/services/library_actions.dart';

final libraryActionsProvider = Provider<LibraryActions>(
  (ref) => LibraryActions(
    documents: ref.watch(documentRepositoryProvider),
    storage: ref.watch(libraryStorageProvider),
  ),
);

/// Every folder in one stream.
///
/// The tree is tens of rows, so fetching it whole turns breadcrumbs, the move picker and the cycle
/// check into in-memory walks rather than recursive queries.
final allFoldersProvider = StreamProvider<List<Folder>>(
  (ref) => ref.watch(folderRepositoryProvider).watchAll(),
);

/// The folders directly inside another - null for the library root.
final childFoldersProvider = StreamProvider.autoDispose.family<List<Folder>, int?>(
  (ref, parentId) => ref.watch(folderRepositoryProvider).watchChildren(parentId),
);

final folderProvider = StreamProvider.autoDispose.family<Folder?, int>(
  (ref, id) => ref.watch(folderRepositoryProvider).watchById(id),
);

/// The chain from the root down to a folder, for breadcrumbs.
final folderPathProvider = FutureProvider.autoDispose.family<List<Folder>, int>(
  (ref, id) async {
    // Depends on the folder list so a rename or a move higher up refreshes the trail.
    ref.watch(allFoldersProvider);
    return ref.watch(folderRepositoryProvider).pathTo(id);
  },
);

final folderDocumentCountProvider = StreamProvider.autoDispose.family<int, int>(
  (ref, folderId) => ref.watch(folderRepositoryProvider).watchDocumentCount(folderId),
);
