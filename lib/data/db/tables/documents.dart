import 'package:drift/drift.dart';

import 'package:verengai/domain/models/enums.dart';
import 'package:verengai/data/db/tables/folders.dart';

/// One imported PDF.
///
/// [fileHash] is the SHA-256 of the file's bytes and is unique, which makes re-importing the same
/// PDF - a common accident when the same paper arrives twice by email - a no-op that reopens the
/// existing entry rather than duplicating it.
@DataClassName('Document')
@TableIndex(name: 'idx_documents_folder', columns: {#folderId})
@TableIndex(name: 'idx_documents_status', columns: {#status})
@TableIndex(name: 'idx_documents_last_opened', columns: {#lastOpenedAt})
@TableIndex(name: 'idx_documents_favourite', columns: {#isFavourite})
class Documents extends Table {
  IntColumn get id => integer().autoIncrement()();

  /// Display name. Renaming a document changes this and never touches the file.
  TextColumn get title => text().withLength(min: 1, max: 255)();

  /// The name the file arrived with, kept for sharing and for the details screen.
  TextColumn get fileName => text()();

  /// Absolute path inside the Verengai folder on shared storage.
  ///
  /// A real filesystem path, not a content URI: the library lives somewhere the user can open in a
  /// file manager, so the app works with it the same way anything else would.
  TextColumn get filePath => text()();

  TextColumn get fileHash => text().unique()();
  IntColumn get fileSizeBytes => integer()();

  /// Every document lives in a directory, because every document is a file in one. Unfiled
  /// documents live in the system `Inbox` folder rather than in no folder at all.
  ///
  /// `restrict` rather than `cascade`: deleting a folder row must not be able to delete the user's
  /// files as a side effect. The folder delete flow empties the folder first.
  IntColumn get folderId =>
      integer().references(Folders, #id, onDelete: KeyAction.restrict)();

  TextColumn get status =>
      textEnum<DocumentStatus>().withDefault(const Constant('unread'))();
  BoolColumn get isFavourite => boolean().withDefault(const Constant(false))();

  IntColumn get totalPages => integer().withDefault(const Constant(0))();
  IntColumn get currentPage => integer().withDefault(const Constant(1))();

  /// The furthest page ever reached, which unlike [currentPage] never moves backwards. Used by the
  /// statistics rather than by the reader.
  IntColumn get maxPageReached => integer().withDefault(const Constant(1))();

  DateTimeColumn get lastOpenedAt => dateTime().nullable()();
  DateTimeColumn get completedAt => dateTime().nullable()();

  /// Set when a scan cannot find the file any more.
  ///
  /// The row is kept rather than deleted: the notes, highlights, progress and reading history are
  /// worth more than the row costs, and the hash means the file can be re-attached if it comes
  /// back - restored from a backup, or simply moved back.
  DateTimeColumn get missingSince => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}
