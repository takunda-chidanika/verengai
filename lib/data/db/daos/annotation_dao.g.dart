// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'annotation_dao.dart';

// ignore_for_file: type=lint
mixin _$AnnotationDaoMixin on DatabaseAccessor<AppDatabase> {
  $FoldersTable get folders => attachedDatabase.folders;
  $DocumentsTable get documents => attachedDatabase.documents;
  $BookmarksTable get bookmarks => attachedDatabase.bookmarks;
  $NotesTable get notes => attachedDatabase.notes;
  $HighlightsTable get highlights => attachedDatabase.highlights;
  AnnotationDaoManager get managers => AnnotationDaoManager(this);
}

class AnnotationDaoManager {
  final _$AnnotationDaoMixin _db;
  AnnotationDaoManager(this._db);
  $$FoldersTableTableManager get folders =>
      $$FoldersTableTableManager(_db.attachedDatabase, _db.folders);
  $$DocumentsTableTableManager get documents =>
      $$DocumentsTableTableManager(_db.attachedDatabase, _db.documents);
  $$BookmarksTableTableManager get bookmarks =>
      $$BookmarksTableTableManager(_db.attachedDatabase, _db.bookmarks);
  $$NotesTableTableManager get notes =>
      $$NotesTableTableManager(_db.attachedDatabase, _db.notes);
  $$HighlightsTableTableManager get highlights =>
      $$HighlightsTableTableManager(_db.attachedDatabase, _db.highlights);
}
