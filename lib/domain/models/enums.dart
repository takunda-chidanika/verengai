/// Enumerations shared across the data and presentation layers.
///
/// Every one of these is persisted by drift as text rather than an index, so the database stays
/// readable in the sqlite3 CLI and adding a case later cannot silently renumber existing rows.
library;

/// Where the reader has got to in a document.
///
/// Derived progress (`currentPage / totalPages`) lives on the row as a getter, but status is stored,
/// because "Completed" can be set by hand and must survive the user reopening the book at page 1.
enum DocumentStatus { unread, reading, completed }

/// Continuous scrolling or one page at a time.
enum PageMode { continuous, single }

/// Which way pages advance.
///
/// Vestigial. Reading is vertical only - the reader clamps the view so a page can never be scrolled
/// sideways at reading zoom, which leaves nothing for a horizontal mode to mean. The column is kept
/// because dropping it would need a schema version of its own; the next migration that happens for
/// another reason should take it.
@Deprecated('Reading is vertical only; this is kept for the database column')
enum ReadingDirection { vertical, horizontal }

/// The reading theme. Applied as a screen-space filter over the rendered page - Verengai never
/// modifies the source PDF.
enum ReaderThemeMode { light, dark, sepia, night }

/// The app-level theme, which additionally may follow the system setting.
enum AppThemeMode { system, light, dark, sepia, night }

/// The app theme until the reader picks one, and while the saved choice is still loading.
///
/// Sepia rather than following the system, so a phone in dark mode does not open books dark.
const defaultAppThemeMode = AppThemeMode.sepia;

/// Whether the reader pins the screen orientation.
enum OrientationLock { auto, portrait, landscape }

/// How a highlight is drawn.
enum HighlightStyle { highlight, underline }

/// Library shelf filters, matching BRD section 10.
enum LibraryFilter { all, reading, unread, completed, favourites }

/// Library sort orders, matching BRD section 10.
enum LibrarySort { recentlyOpened, recentlyAdded, name, progress, lastRead }

/// List or grid presentation of the library.
enum LibraryView { list, grid }

extension LibraryFilterLabel on LibraryFilter {
  String get label => switch (this) {
        LibraryFilter.all => 'All',
        LibraryFilter.reading => 'Reading',
        LibraryFilter.unread => 'Unread',
        LibraryFilter.completed => 'Completed',
        LibraryFilter.favourites => 'Favourites',
      };
}

extension LibrarySortLabel on LibrarySort {
  String get label => switch (this) {
        LibrarySort.recentlyOpened => 'Recently opened',
        LibrarySort.recentlyAdded => 'Recently added',
        LibrarySort.name => 'Name',
        LibrarySort.progress => 'Progress',
        LibrarySort.lastRead => 'Last read',
      };
}

extension DocumentStatusLabel on DocumentStatus {
  String get label => switch (this) {
        DocumentStatus.unread => 'Unread',
        DocumentStatus.reading => 'Reading',
        DocumentStatus.completed => 'Completed',
      };
}

extension ReaderThemeModeLabel on ReaderThemeMode {
  String get label => switch (this) {
        ReaderThemeMode.light => 'Light',
        ReaderThemeMode.dark => 'Dark',
        ReaderThemeMode.sepia => 'Sepia',
        ReaderThemeMode.night => 'Night',
      };
}

extension HighlightStyleName on HighlightStyle {
  /// Resolves a stored name, defaulting rather than throwing on anything unexpected.
  static HighlightStyle parse(String? name) => HighlightStyle.values.firstWhere(
        (style) => style.name == name,
        orElse: () => HighlightStyle.highlight,
      );
}

extension DocumentStatusName on DocumentStatus {
  /// Resolves a stored name, defaulting rather than throwing on anything unexpected.
  static DocumentStatus parse(String? name) => DocumentStatus.values.firstWhere(
        (status) => status.name == name,
        orElse: () => DocumentStatus.unread,
      );
}
