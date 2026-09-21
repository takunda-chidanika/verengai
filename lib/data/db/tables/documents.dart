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

  /// Absolute path inside app-private storage. Imports are always copied there.
  TextColumn get filePath => text()();

  TextColumn get fileHash => text().unique()();
  IntColumn get fileSizeBytes => integer()();

  /// Null means the document sits at the top of the library rather than in a folder. Deleting a
  /// folder sets this to null rather than deleting the books inside it.
  IntColumn get folderId =>
      integer().nullable().references(Folders, #id, onDelete: KeyAction.setNull)();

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
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}
