import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:verengai/core/platform/storage_channel.dart';
import 'package:verengai/domain/services/folder_naming.dart';

/// Owns the `Verengai` folder on shared storage.
///
/// The library is a real directory tree the user can open in any file manager, not a private cache
/// of hashed blobs. An app folder is a directory; a document is a file in one, under its own name.
/// That is the whole point: the folder and the app agree about what the library contains, and
/// uninstalling no longer takes the documents with it.
class LibraryStorage {
  LibraryStorage({
    this._channel = const StorageChannel(),
    this._rootOverride,
  });

  final StorageChannel _channel;

  /// Set in tests, which have no Android storage to talk to. Passed as `rootOverride`.
  final Directory? _rootOverride;

  Directory? _cachedRoot;

  static const folderName = 'Verengai';
  static const inboxName = 'Inbox';

  /// `<shared storage>/Verengai`, created if missing.
  ///
  /// Throws [StorageUnavailable] when shared storage cannot be reached, which is what happens
  /// without All files access. Callers treat that as "show the permission gate", not as a crash.
  Future<Directory> root() async {
    final cached = _cachedRoot;
    if (cached != null) return cached;

    final override = _rootOverride;
    if (override != null) {
      if (!override.existsSync()) await override.create(recursive: true);
      return _cachedRoot = override;
    }

    final external = await _channel.externalRoot();
    if (external == null) {
      throw const StorageUnavailable('Shared storage could not be reached.');
    }

    final dir = Directory(p.join(external, folderName));
    try {
      if (!dir.existsSync()) await dir.create(recursive: true);
    } on FileSystemException catch (error) {
      // Almost always the missing permission rather than a real disk problem.
      throw StorageUnavailable(error.message);
    }
    return _cachedRoot = dir;
  }

  /// Where unfiled documents live.
  Future<Directory> inbox() => ensureDirectory(const [inboxName]);

  /// Creates a nested directory under the root, sanitising every segment.
  Future<Directory> ensureDirectory(List<String> segments) async {
    var dir = await root();
    for (final raw in segments) {
      final checked = sanitiseFolderName(raw);
      if (checked is! NameOk) {
        throw StorageUnavailable('"$raw" cannot be used as a folder name.');
      }
      dir = Directory(p.join(dir.path, checked.value));
      if (!dir.existsSync()) await dir.create();
    }
    return dir;
  }

  /// The path of a document relative to the Verengai folder, for display and for matching a file
  /// back to its row after it has been moved about.
  Future<String> relativePath(String absolutePath) async {
    final base = (await root()).path;
    return p.isWithin(base, absolutePath) ? p.relative(absolutePath, from: base) : absolutePath;
  }

  /// Whether a path lies inside the library.
  Future<bool> contains(String absolutePath) async {
    try {
      return p.isWithin((await root()).path, absolutePath);
    } on StorageUnavailable {
      return false;
    }
  }

  /// Hashes a file without reading it into memory.
  ///
  /// Academic PDFs run to hundreds of megabytes; loading one to digest it would spike memory on
  /// exactly the devices least able to afford it.
  Future<String> hashOf(File source) async {
    final digest = await source.openRead().transform(sha256).first;
    return digest.toString();
  }

  /// Moves a file into the library, verifying it arrived intact before removing the original.
  ///
  /// The verification is not ceremony. This deletes a file the user may have no other copy of, and
  /// re-reading what actually landed is the only thing standing between a bad write and a permanent
  /// loss. It costs one extra sequential pass.
  ///
  /// A rename is used where the source is already on the same filesystem, which is instant. Moving
  /// from app-private storage to shared storage crosses a mount point, where rename fails, so that
  /// falls back to copy-then-delete.
  Future<StoredPdf> moveIn(
    File source,
    Directory destination, {
    required String name,
    bool deleteSource = true,
  }) async {
    if (!source.existsSync()) {
      throw StorageUnavailable('That file is no longer there.');
    }

    final checked = sanitiseFileName(name);
    final safeName = checked is NameOk ? checked.value : 'Document.pdf';
    final taken = destination
        .listSync()
        .map((e) => p.basename(e.path))
        .toSet();
    final target = File(p.join(destination.path, withoutCollision(safeName, taken)));

    final expected = await hashOf(source);
    final size = await source.length();

    var renamed = false;
    if (deleteSource) {
      try {
        await source.rename(target.path);
        renamed = true;
      } on FileSystemException {
        // Different filesystem. Copy instead.
        renamed = false;
      }
    }

    if (!renamed) {
      await source.copy(target.path);
      final landed = await hashOf(target);
      if (landed != expected) {
        await target.delete();
        throw StorageUnavailable('The file did not copy correctly, so nothing was removed.');
      }
      if (deleteSource) await source.delete();
    }

    return StoredPdf(path: target.path, hash: expected, sizeBytes: size);
  }

  /// Every PDF in the library, with its path relative to the root.
  Future<List<ScannedPdf>> scan() async {
    final base = await root();
    final found = <ScannedPdf>[];

    await for (final entity in base.list(recursive: true, followLinks: false)) {
      if (entity is! File) continue;
      // Anything that is not a PDF belongs to the user and is left completely alone.
      if (p.extension(entity.path).toLowerCase() != '.pdf') continue;
      found.add(
        ScannedPdf(
          path: entity.path,
          relativePath: p.relative(entity.path, from: base.path),
          sizeBytes: await entity.length(),
        ),
      );
    }
    return found;
  }

  /// Every directory in the library, relative to the root.
  Future<List<String>> scanDirectories() async {
    final base = await root();
    final found = <String>[];
    await for (final entity in base.list(recursive: true, followLinks: false)) {
      if (entity is Directory) {
        found.add(p.relative(entity.path, from: base.path));
      }
    }
    found.sort((a, b) => a.length.compareTo(b.length)); // parents before children
    return found;
  }

  Future<void> delete(String path) async {
    final file = File(path);
    if (file.existsSync()) await file.delete();
  }

  bool exists(String path) => File(path).existsSync();

  /// Total bytes held by the library.
  ///
  /// Recursive, because the library is a tree now - a flat listing would quietly report only
  /// whatever happened to sit at the top level.
  Future<int> usedBytes() async {
    final base = await root();
    var total = 0;
    await for (final entity in base.list(recursive: true, followLinks: false)) {
      if (entity is File) total += await entity.length();
    }
    return total;
  }
}

/// Where a document ended up.
class StoredPdf {
  const StoredPdf({required this.path, required this.hash, required this.sizeBytes});

  final String path;
  final String hash;
  final int sizeBytes;
}

/// A PDF found on disk during a scan.
class ScannedPdf {
  const ScannedPdf({
    required this.path,
    required this.relativePath,
    required this.sizeBytes,
  });

  final String path;
  final String relativePath;
  final int sizeBytes;
}

/// Shared storage cannot be reached - almost always the missing permission.
class StorageUnavailable implements Exception {
  const StorageUnavailable(this.message);

  final String message;

  @override
  String toString() => message;
}
