import 'package:drift/drift.dart';

import 'package:verengai/data/db/app_database.dart';

class FolderRepository {
  FolderRepository(this._db);

  final AppDatabase _db;

  Stream<List<Folder>> watchAll() => _db.folderDao.watchAll();

  Stream<List<Folder>> watchChildren(int? parentId) => _db.folderDao.watchChildren(parentId);

  Stream<Folder?> watchById(int id) => _db.folderDao.watchById(id);

  Future<Folder?> findById(int id) => _db.folderDao.findById(id);

  Stream<int> watchDocumentCount(int folderId) => _db.documentDao.watchCountForFolder(folderId);

  Future<int> create(String name, {int? parentId}) => _db.folderDao.insertFolder(
        FoldersCompanion.insert(name: name, parentId: Value(parentId)),
      );

  Future<void> rename(int id, String name) => _db.folderDao.rename(id, name);

  Future<void> delete(int id) => _db.folderDao.deleteFolder(id);

  /// Moves [id] under [newParentId], refusing moves that would detach the tree.
  ///
  /// Dropping a folder into one of its own descendants would orphan the whole branch from the root
  /// while leaving every row intact - the folders would simply stop being reachable. The schema
  /// cannot express that constraint, so it is enforced here.
  Future<bool> move(int id, int? newParentId) async {
    if (id == newParentId) return false;
    if (newParentId != null && await isDescendant(candidate: newParentId, ancestor: id)) {
      return false;
    }
    await _db.folderDao.move(id, newParentId);
    return true;
  }

  /// Whether [candidate] sits anywhere beneath [ancestor].
  Future<bool> isDescendant({required int candidate, required int ancestor}) async {
    final all = {for (final f in await _db.folderDao.allFolders()) f.id: f};
    var current = all[candidate];
    // Bounded by the number of folders, so a cycle already in the data cannot hang this.
    var guard = all.length + 1;
    while (current != null && guard-- > 0) {
      if (current.id == ancestor) return true;
      final parentId = current.parentId;
      if (parentId == null) return false;
      current = all[parentId];
    }
    return false;
  }

  /// The chain from the library root down to [folderId], for breadcrumbs.
  Future<List<Folder>> pathTo(int folderId) async {
    final all = {for (final f in await _db.folderDao.allFolders()) f.id: f};
    final path = <Folder>[];
    var current = all[folderId];
    var guard = all.length + 1;
    while (current != null && guard-- > 0) {
      path.insert(0, current);
      final parentId = current.parentId;
      if (parentId == null) break;
      current = all[parentId];
    }
    return path;
  }
}
