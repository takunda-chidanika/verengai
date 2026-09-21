import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:verengai/data/db/app_database.dart';
import 'package:verengai/core/platform/storage_channel.dart';
import 'package:verengai/data/files/library_storage.dart';
import 'package:verengai/domain/services/library_sync.dart';
import 'package:verengai/data/repositories/annotation_repository.dart';
import 'package:verengai/data/repositories/document_repository.dart';
import 'package:verengai/data/repositories/folder_repository.dart';
import 'package:verengai/data/repositories/preference_repository.dart';
import 'package:verengai/data/repositories/reading_state_repository.dart';
import 'package:verengai/data/repositories/session_repository.dart';

/// The data layer's wiring, all in one place.
///
/// These are written by hand rather than generated. drift and riverpod_generator both emit `.g.part`
/// fragments that source_gen merges afterwards, so a generated provider cannot name a drift row
/// class - `Document` and friends do not exist yet when riverpod_generator runs. Most providers in
/// this app expose exactly those types, so hand-writing all of them keeps one consistent style
/// instead of splitting the codebase between two.
///
/// Everything here outlives the widget tree: they wrap a single database connection and a handful of
/// stateless repositories, and tearing SQLite down each time the user changes tab would be absurd.

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final database = AppDatabase();
  ref.onDispose(database.close);
  return database;
});

final documentRepositoryProvider = Provider<DocumentRepository>(
  (ref) => DocumentRepository(ref.watch(appDatabaseProvider)),
);

final folderRepositoryProvider = Provider<FolderRepository>(
  (ref) => FolderRepository(ref.watch(appDatabaseProvider)),
);

final annotationRepositoryProvider = Provider<AnnotationRepository>(
  (ref) => AnnotationRepository(ref.watch(appDatabaseProvider)),
);

final readingStateRepositoryProvider = Provider<ReadingStateRepository>(
  (ref) => ReadingStateRepository(ref.watch(appDatabaseProvider)),
);

final sessionRepositoryProvider = Provider<SessionRepository>(
  (ref) => SessionRepository(ref.watch(appDatabaseProvider)),
);

final preferenceRepositoryProvider = Provider<PreferenceRepository>(
  (ref) => PreferenceRepository(ref.watch(appDatabaseProvider)),
);

final libraryStorageProvider = Provider<LibraryStorage>((ref) => LibraryStorage());

/// Keeps the library and the Verengai folder in step.
final librarySyncProvider = Provider<LibrarySync>((ref) {
  final sync = LibrarySync(
    storage: ref.watch(libraryStorageProvider),
    documents: ref.watch(documentRepositoryProvider),
    folders: ref.watch(folderRepositoryProvider),
    database: ref.watch(appDatabaseProvider),
  );
  ref.onDispose(sync.dispose);
  return sync;
});

/// Whether the app may write to shared storage. Re-checked on resume, because it can be revoked
/// from system settings at any moment.
final storageAccessProvider = FutureProvider<bool>(
  (ref) => const StorageChannel().hasAccess(),
);
