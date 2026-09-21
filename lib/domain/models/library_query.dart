import 'package:verengai/domain/models/enums.dart';

/// What the library should show: which shelf, in what order, scoped where, matching what.
///
/// Passed as a single value to a Riverpod family so that changing a filter or a sort produces a new
/// stream rather than re-filtering in the widget layer.
class LibraryQuery {
  const LibraryQuery({
    this.filter = LibraryFilter.all,
    this.sort = LibrarySort.recentlyOpened,
    this.search = '',
    this.folderId,
    this.scopedToFolder = false,
  });

  final LibraryFilter filter;
  final LibrarySort sort;
  final String search;

  /// Which folder to list. Null with [scopedToFolder] true means the library root.
  final int? folderId;

  /// When false the query spans every folder, which is what the All shelf and search do.
  final bool scopedToFolder;

  LibraryQuery copyWith({
    LibraryFilter? filter,
    LibrarySort? sort,
    String? search,
    int? folderId,
    bool? scopedToFolder,
    bool clearFolder = false,
  }) =>
      LibraryQuery(
        filter: filter ?? this.filter,
        sort: sort ?? this.sort,
        search: search ?? this.search,
        folderId: clearFolder ? null : (folderId ?? this.folderId),
        scopedToFolder: scopedToFolder ?? this.scopedToFolder,
      );

  @override
  bool operator ==(Object other) =>
      other is LibraryQuery &&
      other.filter == filter &&
      other.sort == sort &&
      other.search == search &&
      other.folderId == folderId &&
      other.scopedToFolder == scopedToFolder;

  @override
  int get hashCode => Object.hash(filter, sort, search, folderId, scopedToFolder);
}
