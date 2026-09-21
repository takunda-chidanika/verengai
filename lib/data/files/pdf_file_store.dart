import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Owns the PDFs on disk.
///
/// Imported files are always *copied* into app-private storage rather than referenced where they
/// were found. A share from Gmail or WhatsApp arrives as a `content://` URI whose read grant dies
/// with the receiving activity, and even a document picked through the system picker can vanish when
/// the owning app clears its data. Copying also means no storage permission is ever required, which
/// is what keeps the app working unchanged across Android 13, 14 and 15.
///
/// Files are named by the SHA-256 of their contents, so importing the same paper twice cannot
/// produce two copies.
class PdfFileStore {
  PdfFileStore({Directory? root}) : _rootOverride = root;

  final Directory? _rootOverride;
  Directory? _cached;

  static const _folderName = 'pdfs';

  Future<Directory> _root() async {
    if (_cached != null) return _cached!;
    final base = _rootOverride ?? await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(base.path, _folderName));
    if (!dir.existsSync()) await dir.create(recursive: true);
    return _cached = dir;
  }

  /// Hashes [source] without loading it into memory.
  ///
  /// Academic PDFs run to hundreds of megabytes; reading the bytes in one go to hash them would
  /// spike memory on exactly the devices least able to afford it.
  Future<String> hashOf(File source) async {
    final digest = await source.openRead().transform(sha256).first;
    return digest.toString();
  }

  /// Copies [source] into app-private storage, returning where it landed.
  ///
  /// If a file with the same contents is already stored, the existing copy is reused.
  Future<StoredPdf> store(File source) async {
    final hash = await hashOf(source);
    final size = await source.length();
    final dir = await _root();
    final target = File(p.join(dir.path, '$hash.pdf'));

    if (!target.existsSync()) {
      await source.copy(target.path);
    }
    return StoredPdf(path: target.path, hash: hash, sizeBytes: size);
  }

  Future<void> delete(String path) async {
    final file = File(path);
    if (file.existsSync()) await file.delete();
  }

  bool exists(String path) => File(path).existsSync();

  /// Total bytes held by stored PDFs, for the Settings screen.
  Future<int> usedBytes() async {
    final dir = await _root();
    if (!dir.existsSync()) return 0;
    var total = 0;
    await for (final entity in dir.list()) {
      if (entity is File) total += await entity.length();
    }
    return total;
  }

  /// Removes stored files no longer referenced by any document row.
  Future<int> pruneOrphans(Set<String> keepPaths) async {
    final dir = await _root();
    if (!dir.existsSync()) return 0;
    var removed = 0;
    await for (final entity in dir.list()) {
      if (entity is File && !keepPaths.contains(entity.path)) {
        await entity.delete();
        removed++;
      }
    }
    return removed;
  }
}

/// Where an imported PDF ended up.
class StoredPdf {
  const StoredPdf({required this.path, required this.hash, required this.sizeBytes});

  final String path;
  final String hash;
  final int sizeBytes;
}
