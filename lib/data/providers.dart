import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'db/app_database.dart';
import 'files/pdf_file_store.dart';
import 'repositories/annotation_repository.dart';
import 'repositories/document_repository.dart';
import 'repositories/folder_repository.dart';
import 'repositories/preference_repository.dart';
import 'repositories/reading_state_repository.dart';
import 'repositories/session_repository.dart';

part 'providers.g.dart';

/// The data layer's wiring, all in one place.
///
/// Every provider here is kept alive for the life of the app. They wrap a single database
/// connection and a handful of stateless repositories; letting them dispose when the last screen
/// looks away would mean tearing down and reopening SQLite as the user moves between tabs.

@Riverpod(keepAlive: true)
AppDatabase appDatabase(Ref ref) {
  final database = AppDatabase();
  ref.onDispose(database.close);
  return database;
}

@Riverpod(keepAlive: true)
DocumentRepository documentRepository(Ref ref) =>
    DocumentRepository(ref.watch(appDatabaseProvider));

@Riverpod(keepAlive: true)
FolderRepository folderRepository(Ref ref) =>
    FolderRepository(ref.watch(appDatabaseProvider));

@Riverpod(keepAlive: true)
AnnotationRepository annotationRepository(Ref ref) =>
    AnnotationRepository(ref.watch(appDatabaseProvider));

@Riverpod(keepAlive: true)
ReadingStateRepository readingStateRepository(Ref ref) =>
    ReadingStateRepository(ref.watch(appDatabaseProvider));

@Riverpod(keepAlive: true)
SessionRepository sessionRepository(Ref ref) =>
    SessionRepository(ref.watch(appDatabaseProvider));

@Riverpod(keepAlive: true)
PreferenceRepository preferenceRepository(Ref ref) =>
    PreferenceRepository(ref.watch(appDatabaseProvider));

@Riverpod(keepAlive: true)
PdfFileStore pdfFileStore(Ref ref) => PdfFileStore();
