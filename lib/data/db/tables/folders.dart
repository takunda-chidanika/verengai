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
  IntColumn get parentId =>
      integer().nullable().references(Folders, #id, onDelete: KeyAction.cascade)();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}
