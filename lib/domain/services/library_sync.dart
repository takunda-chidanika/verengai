import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:path/path.dart' as p;
import 'package:verengai/data/db/app_database.dart';
import 'package:verengai/data/files/library_storage.dart';
import 'package:verengai/data/repositories/document_repository.dart';
import 'package:verengai/data/repositories/folder_repository.dart';

/// What a scan did, for the message shown afterwards.
class SyncResult {
  const SyncResult({
    this.added = 0,
    this.moved = 0,
    this.missing = 0,
    this.foldersAdopted = 0,
    this.restored = 0,
  });

  final int added;
  final int moved;
  final int missing;
  final int foldersAdopted;
  final int restored;

  bool get isEmpty =>
      added == 0 && moved == 0 && missing == 0 && foldersAdopted == 0 && restored == 0;
}

/// Keeps the library and the Verengai folder agreeing with each other.
///
/// The folder is the user's, and they can move, rename or delete anything in it with a file manager
/// at any time. The app therefore treats the tree as the truth and reconciles against it rather than
/// assuming its own rows are correct.
///
/// Two mechanisms, and only one of them is a guarantee. [watch] is live but cannot be relied on: on
/// Android 11+ shared storage is a FUSE mount where inotify does not reliably fire for writes made
/// by other processes, so a file dropped in by a file manager may raise no event at all. [scan],
/// run on launch and on resume, is what actually keeps things in step.
class LibrarySync {
  LibrarySync({
    required this.storage,
    required this.documents,
    required this.folders,
    required this.database,
  });

  final LibraryStorage storage;
  final DocumentRepository documents;
  final FolderRepository folders;
  final AppDatabase database;

  StreamSubscription<FileSystemEvent>? _subscription;
  Timer? _debounce;
  bool _running = false;

  /// Moves documents still living in app-private storage into the Verengai folder.
  ///
  /// Everything imported before the library moved out of the app's own storage is still where it
  /// was. Those files are invisible to the user and would be lost on uninstall, so they are brought
  /// across one at a time.
  ///
  /// Resumable by construction: progress is the row's own path, so a kill part way through simply
  /// means the next launch carries on. Nothing is deleted until the copy has been verified, and a
  /// row whose file has already gone is left for [scan] to mark missing rather than being dropped.
  Future<int> relocateLegacy() async {
    final Directory inbox;
    try {
      inbox = await storage.inbox();
    } on StorageUnavailable {
      return 0;
    }

    var moved = 0;
    for (final document in await documents.all()) {
      if (await storage.contains(document.filePath)) continue;

      final source = File(document.filePath);
      if (!source.existsSync()) continue;

      try {
        // Crosses a mount point, so this copies, verifies and only then removes the original.
        final stored = await storage.moveIn(
          source,
          inbox,
          name: p.basename(document.filePath),
        );
        await database.documentDao.updateFields(
          document.id,
          DocumentsCompanion(
            filePath: Value(stored.path),
            fileName: Value(p.basename(stored.path)),
            folderId: Value(await folders.inboxId()),
          ),
        );
        moved++;
      } on StorageUnavailable {
        // Verification failed, so the original is untouched. Left for the next launch.
        continue;
      } on FileSystemException {
        continue;
      }
    }
    return moved;
  }

  /// Reconciles the database against the folder.
  Future<SyncResult> scan() async {
    if (_running) return const SyncResult();
    _running = true;
    try {
      return await _scan();
    } on StorageUnavailable {
      // No access yet. Nothing to reconcile against, and nothing to report.
      return const SyncResult();
    } finally {
      _running = false;
    }
  }

  Future<SyncResult> _scan() async {
    final onDisk = await storage.scan();
    final rows = await documents.all();
    final inbox = await folders.inboxId();

    final byPath = {for (final row in rows) row.filePath: row};
    final claimed = <int>{};

    var added = 0;
    var moved = 0;
    var restored = 0;

    final foldersAdopted = await _adoptDirectories();

    for (final file in onDisk) {
      final direct = byPath[file.path];
      if (direct != null) {
        claimed.add(direct.id);
        // A row previously marked missing whose file is back where it belongs.
        if (direct.missingSince != null) {
          await database.documentDao.updateFields(
            direct.id,
            const DocumentsCompanion(missingSince: Value(null)),
          );
          restored++;
        }
        continue;
      }

      // Unknown path. Hash it and see whether it is a document that simply moved - size first,
      // because it costs nothing and rules out almost everything.
      final hash = await storage.hashOf(File(file.path));
      final existing = await documents.findByHash(hash);

      if (existing != null) {
        claimed.add(existing.id);
        await database.documentDao.updateFields(
          existing.id,
          DocumentsCompanion(
            filePath: Value(file.path),
            fileName: Value(p.basename(file.path)),
            folderId: Value(await _folderForPath(file.relativePath, inbox)),
            missingSince: const Value(null),
          ),
        );
        if (existing.missingSince != null) {
          restored++;
        } else {
          moved++;
        }
        continue;
      }

      // Genuinely new: someone put a PDF in the folder. The folder is the library, so it joins it.
      await documents.create(
        DocumentsCompanion.insert(
          title: _titleFrom(p.basename(file.path)),
          fileName: p.basename(file.path),
          filePath: file.path,
          fileHash: hash,
          fileSizeBytes: file.sizeBytes,
          folderId: await _folderForPath(file.relativePath, inbox),
        ),
      );
      added++;
    }

    // Anything the scan did not account for has gone from the folder.
    var missing = 0;
    for (final row in rows) {
      if (claimed.contains(row.id)) continue;
      if (row.missingSince != null) continue;
      if (!await storage.contains(row.filePath)) continue;

      await database.documentDao.updateFields(
        row.id,
        DocumentsCompanion(missingSince: Value(DateTime.now())),
      );
      missing++;
    }

    return SyncResult(
      added: added,
      moved: moved,
      missing: missing,
      foldersAdopted: foldersAdopted,
      restored: restored,
    );
  }

  /// Creates folder rows for directories the user made themselves.
  Future<int> _adoptDirectories() async {
    final onDisk = await storage.scanDirectories();
    final known = await database.folderDao.allFolders();
    final byPath = <String, int>{};

    for (final folder in known) {
      final path = folder.directoryPath;
      if (path != null) byPath[await storage.relativePath(path)] = folder.id;
    }

    var adopted = 0;
    for (final relative in onDisk) {
      if (byPath.containsKey(relative)) continue;

      final segments = p.split(relative);
      final name = segments.last;
      final parentPath = segments.length > 1 ? p.joinAll(segments.sublist(0, segments.length - 1)) : null;
      final parentId = parentPath == null ? null : byPath[parentPath];

      // The Inbox already has a row; adopting it again would create a duplicate.
      final existing = known.where(
        (f) => f.name.toLowerCase() == name.toLowerCase() && f.parentId == parentId,
      );
      if (existing.isNotEmpty) {
        byPath[relative] = existing.first.id;
        continue;
      }

      final id = await database.folderDao.insertFolder(
        FoldersCompanion.insert(name: name, parentId: Value(parentId)),
      );
      await database.folderDao.setDirectoryPath(
        id,
        p.join((await storage.root()).path, relative),
      );
      byPath[relative] = id;
      adopted++;
    }
    return adopted;
  }

  /// The folder a file belongs to, given where it sits in the tree.
  Future<int> _folderForPath(String relativePath, int inbox) async {
    final directory = p.dirname(relativePath);
    if (directory == '.' || directory.isEmpty) {
      // A loose PDF at the top of the folder. Everything lives in a directory, so it joins the
      // Inbox rather than becoming a special case in every query.
      return inbox;
    }

    final all = await database.folderDao.allFolders();
    for (final folder in all) {
      final path = folder.directoryPath;
      if (path == null) continue;
      if (await storage.relativePath(path) == directory) return folder.id;
    }
    return inbox;
  }

  static String _titleFrom(String fileName) {
    final withoutExtension = p.basenameWithoutExtension(fileName).trim();
    return withoutExtension.isEmpty ? fileName : withoutExtension;
  }

  /// Watches the folder for changes made outside the app.
  ///
  /// Best effort by nature - see the class comment. Events are debounced because a single file
  /// copy raises several, and a scan is cheap but not free.
  Future<void> watch() async {
    if (_subscription != null) return;
    if (!FileSystemEntity.isWatchSupported) return;

    try {
      final root = await storage.root();
      _subscription = root.watch(recursive: true).listen(
        (_) {
          _debounce?.cancel();
          _debounce = Timer(const Duration(seconds: 2), scan);
        },
        onError: (Object _) {
          // Watching is a bonus; the scan on resume is the guarantee.
        },
      );
    } on StorageUnavailable {
      // Nothing to watch yet.
    }
  }

  Future<void> dispose() async {
    _debounce?.cancel();
    await _subscription?.cancel();
    _subscription = null;
  }
}
