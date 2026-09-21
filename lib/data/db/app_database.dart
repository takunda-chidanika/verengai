import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

// The generated code is a `part` of this library, so every type it names must be imported here -
// parts cannot carry imports of their own. That covers the stored enums and the highlight geometry.
import 'package:verengai/domain/models/enums.dart';
import 'package:verengai/domain/models/highlight_rects.dart';
import 'package:verengai/data/db/converters.dart';

import 'package:verengai/data/db/daos/annotation_dao.dart';
import 'package:verengai/data/db/daos/document_dao.dart';
import 'package:verengai/data/db/daos/folder_dao.dart';
import 'package:verengai/data/db/daos/preference_dao.dart';
import 'package:verengai/data/db/daos/session_dao.dart';
import 'package:verengai/data/db/tables/bookmarks.dart';
import 'package:verengai/data/db/tables/document_settings.dart';
import 'package:verengai/data/db/tables/documents.dart';
import 'package:verengai/data/db/tables/folders.dart';
import 'package:verengai/data/db/tables/highlights.dart';
import 'package:verengai/data/db/tables/notes.dart';
import 'package:verengai/data/db/tables/preferences.dart';
import 'package:verengai/data/db/tables/reading_sessions.dart';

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
  include: {'tables/folders.drift'},
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
      : super(executor ?? driftDatabase(name: _dbName));

  /// An in-memory database for tests.
  AppDatabase.forTesting(super.executor);

  static const _dbName = 'verengai';

  @override
  int get schemaVersion => 2;

  /// The name of the folder every unfiled document lives in.
  static const inboxFolderName = 'Inbox';

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
          await _createInbox();
        },
        onUpgrade: (m, from, to) async {
          if (from < 2) await _upgradeToV2(m);
        },
        beforeOpen: (details) async {
          // Cascades are what keep annotations from outliving their document, and SQLite leaves
          // foreign keys off unless asked - per connection, so this belongs here rather than in a
          // one-off migration.
          await customStatement('PRAGMA foreign_keys = ON');
        },
      );

  Future<int> _createInbox() async {
    return into(folders).insert(
      FoldersCompanion.insert(name: inboxFolderName, isSystem: const Value(true)),
    );
  }

  /// v1 kept files in app-private storage and let a document sit in no folder at all. v2 gives
  /// every document a folder, because every document is now a file in a real directory.
  ///
  /// Foreign keys have to be off for this: making `folderId` NOT NULL means rebuilding the table,
  /// and the old and new tables coexist for part of it. `PRAGMA foreign_keys` is a no-op inside a
  /// transaction, so it is set around one rather than within it.
  Future<void> _upgradeToV2(Migrator m) async {
    await customStatement('PRAGMA foreign_keys = OFF');
    try {
      await transaction(() async {
        // Folders first: they are the target of the foreign key that is about to become required.
        await m.addColumn(folders, folders.directoryPath);
        await m.addColumn(folders, folders.isSystem);

        // The Inbox has to exist before any document can be pointed at it.
        final existing = await (select(folders)
              ..where((f) => f.isSystem.equals(true))
              ..limit(1))
            .getSingleOrNull();
        final inboxId = existing?.id ?? await _createInbox();

        // Rebuild documents: folderId becomes NOT NULL, and anything previously unfiled lands in
        // the Inbox rather than being dropped.
        await m.alterTable(
          TableMigration(
            documents,
            columnTransformer: {
              documents.folderId: CustomExpression<int>('COALESCE(folder_id, $inboxId)'),
            },
            newColumns: [documents.missingSince],
          ),
        );

        await m.create(idxFoldersSiblingName);
      });
    } finally {
      await customStatement('PRAGMA foreign_keys = ON');
    }
  }
}
