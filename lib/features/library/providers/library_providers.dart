import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:verengai/data/db/app_database.dart';
import 'package:verengai/data/providers.dart';
import 'package:verengai/domain/models/enums.dart';
import 'package:verengai/domain/models/library_query.dart';

/// The documents matching a query.
///
/// The query is the family argument rather than being read from another provider, so the same
/// stream logic serves the library shelves, a folder listing and the search screen without any of
/// them having to know about the others.
final libraryDocumentsProvider =
    StreamProvider.autoDispose.family<List<Document>, LibraryQuery>(
  (ref, query) => ref.watch(documentRepositoryProvider).watchLibrary(query),
);

/// The library screen's current filter, sort, search term and folder.
class LibraryQueryController extends Notifier<LibraryQuery> {
  @override
  LibraryQuery build() => const LibraryQuery();

  void setFilter(LibraryFilter filter) => state = state.copyWith(filter: filter);

  void setSort(LibrarySort sort) {
    state = state.copyWith(sort: sort);
    ref.read(preferenceRepositoryProvider).setLibrarySort(sort);
  }

  void setSearch(String term) => state = state.copyWith(search: term);

  void clearSearch() => state = state.copyWith(search: '');
}

final libraryQueryProvider =
    NotifierProvider<LibraryQueryController, LibraryQuery>(LibraryQueryController.new);

/// Documents the reader is part way through, newest first - the Continue Reading rail.
final continueReadingProvider = StreamProvider.autoDispose<List<Document>>(
  (ref) => ref.watch(documentRepositoryProvider).watchContinueReading(),
);

/// Anything opened lately, whatever its status.
final recentDocumentsProvider = StreamProvider.autoDispose<List<Document>>(
  (ref) => ref.watch(documentRepositoryProvider).watchRecent(),
);
