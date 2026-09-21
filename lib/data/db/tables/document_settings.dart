import 'package:drift/drift.dart';

import 'package:verengai/domain/models/enums.dart';
import 'package:verengai/data/db/tables/documents.dart';

/// Per-document reading state and preferences - the heart of BRD sections 15 and 16.
///
/// The primary key *is* the foreign key, giving a strict one-to-one with [Documents] and making it
/// impossible to end up with two sets of settings for one book.
///
/// Position is stored relative to the page rather than as an absolute layout offset. Layout
/// coordinates shift with orientation, page mode and viewer margins, so an absolute offset restores
/// to the wrong place the moment any of those change; "34% down page 47 at 1.25x fit-width" is
/// meaningful in every configuration.
@DataClassName('DocumentSetting')
class DocumentSettings extends Table {
  IntColumn get documentId =>
      integer().references(Documents, #id, onDelete: KeyAction.cascade)();

  /// Zoom as a multiple of fit-width, so 1.0 is fit-width whatever the screen. Displayed to the
  /// user as a percentage.
  RealColumn get zoomRelative => real().withDefault(const Constant(1.0))();

  /// Viewport top-left relative to the current page, as a fraction of that page's own size.
  RealColumn get pageOffsetX => real().withDefault(const Constant(0.0))();
  RealColumn get pageOffsetY => real().withDefault(const Constant(0.0))();

  TextColumn get pageMode =>
      textEnum<PageMode>().withDefault(const Constant('continuous'))();
  TextColumn get readingDirection =>
      textEnum<ReadingDirection>().withDefault(const Constant('vertical'))();

  /// Null follows the app theme. Set explicitly, it overrides it for this document only, so
  /// switching one book to Sepia leaves the others alone.
  TextColumn get theme => textEnum<ReaderThemeMode>().nullable()();

  /// Whether the dark theme inverts page pixels. Right for text, wrong for scanned plates.
  BoolColumn get invertPages => boolean().withDefault(const Constant(true))();

  /// 0..1. Null leaves the system brightness alone.
  RealColumn get brightness => real().nullable()();

  TextColumn get orientation =>
      textEnum<OrientationLock>().withDefault(const Constant('auto'))();

  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column<Object>> get primaryKey => {documentId};
}
