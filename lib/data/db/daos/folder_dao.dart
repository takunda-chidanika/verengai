import 'package:drift/drift.dart';

import 'package:verengai/data/db/app_database.dart';
import 'package:verengai/data/db/tables/folders.dart';

part 'folder_dao.g.dart';

@DriftAccessor(tables: [Folders])
class FolderDao extends DatabaseAccessor<AppDatabase> with _$FolderDaoMixin {
  FolderDao(super.db);

  /// Every folder, in one stream.
  ///
  /// The whole tree is fetched rather than one level at a time: it is tens of rows, and having it
  /// all in memory makes breadcrumbs, the move picker and the cycle check trivial in-memory walks
  /// instead of recursive queries.
  Stream<List<Folder>> watchAll() =>
      (select(folders)..orderBy([(f) => OrderingTerm(expression: f.name)])).watch();

  Future<List<Folder>> allFolders() => select(folders).get();

  Stream<List<Folder>> watchChildren(int? parentId) => (select(folders)
        ..where((f) => parentId == null ? f.parentId.isNull() : f.parentId.equals(parentId))
        ..orderBy([(f) => OrderingTerm(expression: f.name)]))
      .watch();

  /// The Inbox row.
  Future<Folder?> findSystemFolder() =>
      (select(folders)..where((f) => f.isSystem.equals(true))..limit(1)).getSingleOrNull();

  Future<Folder?> findById(int id) =>
      (select(folders)..where((f) => f.id.equals(id))).getSingleOrNull();

  Stream<Folder?> watchById(int id) =>
      (select(folders)..where((f) => f.id.equals(id))).watchSingleOrNull();

  Future<int> insertFolder(FoldersCompanion entry) => into(folders).insert(entry);

  Future<int> setDirectoryPath(int id, String path) =>
      (update(folders)..where((f) => f.id.equals(id)))
          .write(FoldersCompanion(directoryPath: Value(path)));

  Future<int> rename(int id, String name) =>
      (update(folders)..where((f) => f.id.equals(id)))
          .write(FoldersCompanion(name: Value(name)));

  Future<int> move(int id, int? newParentId) =>
      (update(folders)..where((f) => f.id.equals(id)))
          .write(FoldersCompanion(parentId: Value(newParentId)));

  /// Deletes the folder. Child folders cascade; documents inside are kept and moved to the root by
  /// the `setNull` action on `Documents.folderId`, because deleting a shelf should not burn the
  /// books on it.
  Future<int> deleteFolder(int id) =>
      (delete(folders)..where((f) => f.id.equals(id))).go();
}
