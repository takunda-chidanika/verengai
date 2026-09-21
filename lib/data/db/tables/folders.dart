import 'package:drift/drift.dart';

/// A user-created folder, nested by adjacency list.
///
/// The tree is user-sized - tens of nodes - so walking [parentId] in memory costs nothing, and
/// renaming or moving a folder never has to rewrite its descendants the way a materialised path
/// would. Cycles are prevented in the repository, not by the schema.
@DataClassName('Folder')
@TableIndex(name: 'idx_folders_parent', columns: {#parentId})
class Folders extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 100)();

  /// The real directory this folder is. Null only in the moment between the row being created and
  /// the directory being made.
  TextColumn get directoryPath => text().nullable()();

  /// True for `Inbox`, which cannot be renamed, moved or deleted because unfiled documents have
  /// nowhere else to be.
  BoolColumn get isSystem => boolean().withDefault(const Constant(false))();
  IntColumn get parentId =>
      integer().nullable().references(Folders, #id, onDelete: KeyAction.cascade)();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}
