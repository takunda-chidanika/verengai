import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

// The generated code is a `part` of this library, so every type it names must be imported here -
// parts cannot carry imports of their own. That covers the stored enums and the highlight geometry.
import '../../domain/models/enums.dart';
import '../../domain/models/highlight_rects.dart';
import 'converters.dart';

import 'daos/annotation_dao.dart';
import 'daos/document_dao.dart';
import 'daos/folder_dao.dart';
import 'daos/preference_dao.dart';
import 'daos/session_dao.dart';
import 'tables/bookmarks.dart';
import 'tables/document_settings.dart';
import 'tables/documents.dart';
import 'tables/folders.dart';
import 'tables/highlights.dart';
import 'tables/notes.dart';
import 'tables/preferences.dart';
import 'tables/reading_sessions.dart';

part 'app_database.g.dart';

/// Verengai's local database. There is no remote counterpart - BRD section 27 requires the whole
/// app to work offline and section 28 keeps documents on the device.
@DriftDatabase(
  tables: [
    Documents,
    DocumentSettings,
    Folders,
    Bookmarks,
    Notes,
    Highlights,
    ReadingSessions,
    Preferences,
  ],
  daos: [DocumentDao, FolderDao, AnnotationDao, SessionDao, PreferenceDao],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
      : super(executor ?? driftDatabase(name: _dbName));

  /// An in-memory database for tests.
  AppDatabase.forTesting(super.executor);

  static const _dbName = 'verengai';

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async => m.createAll(),
        beforeOpen: (details) async {
          // Cascades are what keep annotations from outliving their document, and SQLite leaves
          // foreign keys off unless asked - per connection, so this belongs here rather than in a
          // one-off migration.
          await customStatement('PRAGMA foreign_keys = ON');
        },
      );
}
