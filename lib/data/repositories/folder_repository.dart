import 'dart:io';

import 'package:drift/drift.dart';
import 'package:path/path.dart' as p;
import 'package:verengai/data/db/app_database.dart';
import 'package:verengai/data/files/library_storage.dart';
import 'package:verengai/domain/services/folder_naming.dart';

class FolderRepository {
  FolderRepository(this._db);

  final AppDatabase _db;

  Stream<List<Folder>> watchAll() => _db.folderDao.watchAll();

  /// The real directory a folder maps to, created if it is not there yet.
  ///
  /// Resolved by walking the folder's ancestors rather than trusting the stored path, so a folder
  /// renamed on disk still lands in the right place - the tree is the truth, the column is a cache.
  Future<Directory> directoryFor(int folderId, LibraryStorage storage) async {
    final all = {for (final f in await _db.folderDao.allFolders()) f.id: f};
    final segments = <String>[];
    var current = all[folderId];
    var guard = all.length + 1;
    while (current != null && guard-- > 0) {
      segments.insert(0, current.name);
      final parent = current.parentId;
      if (parent == null) break;
      current = all[parent];
    }
    if (segments.isEmpty) return storage.inbox();

    final directory = await storage.ensureDirectory(segments);
    await _db.folderDao.setDirectoryPath(folderId, directory.path);
    return directory;
  }

  /// The folder unfiled documents belong to, created if it has somehow gone.
  ///
  /// Every document needs a folder now, so this can never fail to return one - a missing Inbox
  /// would make importing impossible rather than merely untidy.
  Future<int> inboxId() async {
    final existing = await _db.folderDao.findSystemFolder();
    if (existing != null) return existing.id;
    return _db.folderDao.insertFolder(
      FoldersCompanion.insert(
        name: AppDatabase.inboxFolderName,
        isSystem: const Value(true),
      ),
    );
  }

  Stream<List<Folder>> watchChildren(int? parentId) => _db.folderDao.watchChildren(parentId);

  Stream<Folder?> watchById(int id) => _db.folderDao.watchById(id);

  Future<Folder?> findById(int id) => _db.folderDao.findById(id);

  Stream<int> watchDocumentCount(int folderId) => _db.documentDao.watchCountForFolder(folderId);

  /// Creates a folder and the directory behind it.
  ///
  /// The directory goes first. The filesystem is shared with the user and nothing rolls it back, so
  /// the irreversible half happens while it can still be reported; the database can always be
  /// rebuilt from the tree by a scan, but not the other way round.
  Future<int> create(String name, {int? parentId, LibraryStorage? storage}) async {
    final checked = sanitiseFolderName(name);
    if (checked is! NameOk) {
      throw FolderOperationFailed((checked as NameRejected).reason);
    }

    final id = await _db.folderDao.insertFolder(
      FoldersCompanion.insert(name: checked.value, parentId: Value(parentId)),
    );

    if (storage != null) {
      try {
        await directoryFor(id, storage);
      } on StorageUnavailable {
        // The row stands; a scan will create the directory once storage is reachable.
      }
    }
    return id;
  }

  /// Renames a folder and its directory, then repairs every path beneath it.
  ///
  /// Child paths do not survive a parent rename, so the descendants are rewritten in the same
  /// transaction rather than left for a later scan to notice.
  Future<void> rename(int id, String name, {LibraryStorage? storage}) async {
    final checked = sanitiseFolderName(name);
    if (checked is! NameOk) {
      throw FolderOperationFailed((checked as NameRejected).reason);
    }

    final folder = await _db.folderDao.findById(id);
    if (folder == null) return;
    if (folder.isSystem) {
      throw const FolderOperationFailed('The Inbox cannot be renamed.');
    }

    if (storage != null) {
      final current = await directoryFor(id, storage);
      final target = Directory(p.join(p.dirname(current.path), checked.value));
      if (current.path != target.path) {
        if (target.existsSync()) {
          throw FolderOperationFailed('There is already a folder called "${checked.value}" here.');
        }
        await current.rename(target.path);
      }
    }

    await _db.folderDao.rename(id, checked.value);
    if (storage != null) await _repairPaths(storage);
  }

  /// Deletes a folder, moving anything inside it to the Inbox first.
  ///
  /// The foreign key is `restrict`, so this cannot silently take documents with it - and that is
  /// deliberate, because a folder row now stands for a real directory holding the user's actual
  /// files. Emptying it first keeps the long-standing promise that deleting a shelf does not burn
  /// the books on it.
  ///
  /// Subfolders are emptied too, depth first, since they cascade when the parent row goes.
  Future<bool> delete(int id, {LibraryStorage? storage}) async {
    final folder = await _db.folderDao.findById(id);
    if (folder == null) return false;
    if (folder.isSystem) return false;

    final inbox = await inboxId();
    final all = await _db.folderDao.allFolders();

    // The folder and everything beneath it, since the whole subtree is about to go.
    final doomed = <int>{id};
    var grew = true;
    while (grew) {
      grew = false;
      for (final candidate in all) {
        final parent = candidate.parentId;
        if (parent != null && doomed.contains(parent) && doomed.add(candidate.id)) {
          grew = true;
        }
      }
    }

    // The files move first. Rows pointing at a directory that has already gone would be worse
    // than files sitting in a folder whose row still exists - a scan can fix the second.
    if (storage != null) {
      final inboxDirectory = await storage.inbox();
      for (final folderId in doomed) {
        for (final document in await _db.documentDao.documentsInFolder(folderId)) {
          final source = File(document.filePath);
          if (!source.existsSync()) continue;
          final moved = await storage.moveIn(
            source,
            inboxDirectory,
            name: p.basename(document.filePath),
          );
          await _db.documentDao.updateFields(
            document.id,
            DocumentsCompanion(filePath: Value(moved.path)),
          );
        }
      }
    }

    await _db.transaction(() async {
      for (final folderId in doomed) {
        await _db.documentDao.moveFolderContents(folderId, inbox);
      }
      await _db.folderDao.deleteFolder(id);
    });

    // The directory is removed last, and only once it is empty - anything the app did not know
    // about is the user's and stays.
    if (storage != null) {
      try {
        final directory = Directory(folder.directoryPath ?? '');
        if (directory.path.isNotEmpty && directory.existsSync()) {
          await directory.delete(recursive: false);
        }
      } on FileSystemException {
        // Not empty, so something of the user's is in there. Leave it alone.
      }
    }
    return true;
  }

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
    final folder = await _db.folderDao.findById(id);
    if (folder != null && folder.isSystem) return false;

    await _db.folderDao.move(id, newParentId);
    return true;
  }

  /// Rewrites every stored directory and file path from the folder tree.
  ///
  /// Called after a rename or a move, when the paths of everything underneath have changed.
  Future<void> _repairPaths(LibraryStorage storage) async {
    final all = await _db.folderDao.allFolders();
    await _db.transaction(() async {
      for (final folder in all) {
        final Directory directory;
        try {
          directory = await directoryFor(folder.id, storage);
        } on StorageUnavailable {
          continue;
        }
        for (final document in await _db.documentDao.documentsInFolder(folder.id)) {
          final moved = p.join(directory.path, p.basename(document.filePath));
          if (moved != document.filePath) {
            await _db.documentDao.updateFields(
              document.id,
              DocumentsCompanion(filePath: Value(moved)),
            );
          }
        }
      }
    });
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

/// A folder operation could not be carried out, with a reason fit to show someone.
class FolderOperationFailed implements Exception {
  const FolderOperationFailed(this.reason);

  final String reason;

  @override
  String toString() => reason;
}
