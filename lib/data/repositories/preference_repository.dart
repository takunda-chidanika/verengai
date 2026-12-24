import 'package:verengai/domain/models/enums.dart';
import 'package:verengai/data/db/app_database.dart';

/// App-wide settings, as opposed to the per-document ones in [ReadingStateRepository].
class PreferenceRepository {
  PreferenceRepository(this._db);

  final AppDatabase _db;

  static const _appTheme = 'app_theme';
  static const _libraryView = 'library_view';
  static const _librarySort = 'library_sort';
  static const _keepScreenOn = 'keep_screen_on';
  static const _defaultOrientation = 'default_orientation';
  static const _silenceWhileReading = 'silence_while_reading';
  static const _nightStrength = 'night_strength';

  // Written before the interruption filter is touched and cleared once it is put back. If the app
  // dies in between, these are what tell the next launch that the phone was left silenced.
  static const _dndActive = 'dnd_active';
  static const _dndPreviousFilter = 'dnd_previous_filter';

  Stream<AppThemeMode> watchAppTheme() => _db.preferenceDao
      .watch(_appTheme)
      .map((v) => _parse(AppThemeMode.values, v) ?? defaultAppThemeMode);

  Future<void> setAppTheme(AppThemeMode mode) =>
      _db.preferenceDao.write(_appTheme, mode.name);

  Stream<LibraryView> watchLibraryView() => _db.preferenceDao
      .watch(_libraryView)
      .map((v) => _parse(LibraryView.values, v) ?? LibraryView.list);

  Future<void> setLibraryView(LibraryView view) =>
      _db.preferenceDao.write(_libraryView, view.name);

  Stream<LibrarySort> watchLibrarySort() => _db.preferenceDao
      .watch(_librarySort)
      .map((v) => _parse(LibrarySort.values, v) ?? LibrarySort.recentlyOpened);

  Future<void> setLibrarySort(LibrarySort sort) =>
      _db.preferenceDao.write(_librarySort, sort.name);

  Stream<bool> watchKeepScreenOn() =>
      _db.preferenceDao.watch(_keepScreenOn).map((v) => v == null || v == 'true');

  Future<void> setKeepScreenOn(bool value) =>
      _db.preferenceDao.write(_keepScreenOn, value.toString());

  /// Which way the reader opens, unless a document says otherwise.
  ///
  /// Landscape by default. A document whose own setting is [OrientationLock.auto] follows this;
  /// one set to portrait or landscape ignores it.
  Stream<OrientationLock> watchDefaultOrientation() => _db.preferenceDao
      .watch(_defaultOrientation)
      .map((v) => _parse(OrientationLock.values, v) ?? OrientationLock.landscape);

  Future<OrientationLock> defaultOrientation() async =>
      _parse(
        OrientationLock.values,
        await _db.preferenceDao.read(_defaultOrientation),
      ) ??
      OrientationLock.landscape;

  Future<void> setDefaultOrientation(OrientationLock lock) =>
      _db.preferenceDao.write(_defaultOrientation, lock.name);

  /// How deep the night theme's wash goes, from 0 (gently warm) to 1 (deep amber and dim).
  ///
  /// One setting for every document: how warm a dark room needs the page is about the reader and
  /// the room, not the book. The theme itself is still chosen per document.
  Stream<double> watchNightStrength() => _db.preferenceDao
      .watch(_nightStrength)
      .map((v) => (double.tryParse(v ?? '') ?? defaultNightStrength).clamp(0.0, 1.0));

  Future<void> setNightStrength(double value) =>
      _db.preferenceDao.write(_nightStrength, value.clamp(0.0, 1.0).toString());

  static const defaultNightStrength = 0.5;

  /// Whether to silence notifications while a document is open.
  ///
  /// Off by default. It needs a special access the user has to grant in system Settings, and an app
  /// that quietly starts changing Do Not Disturb would be exactly the kind of presumption this one
  /// is meant to avoid.
  Stream<bool> watchSilenceWhileReading() =>
      _db.preferenceDao.watch(_silenceWhileReading).map((v) => v == 'true');

  Future<bool> silenceWhileReading() async =>
      await _db.preferenceDao.read(_silenceWhileReading) == 'true';

  Future<void> setSilenceWhileReading(bool value) =>
      _db.preferenceDao.write(_silenceWhileReading, value.toString());

  /// Records that the interruption filter has been changed, and what it was before.
  Future<void> rememberDndChange(int previousFilter) async {
    await _db.preferenceDao.write(_dndPreviousFilter, previousFilter.toString());
    await _db.preferenceDao.write(_dndActive, 'true');
  }

  /// The filter to put back, or null when nothing is outstanding.
  Future<int?> pendingDndRestore() async {
    if (await _db.preferenceDao.read(_dndActive) != 'true') return null;
    return int.tryParse(await _db.preferenceDao.read(_dndPreviousFilter) ?? '');
  }

  Future<void> clearDndChange() => _db.preferenceDao.write(_dndActive, 'false');

  /// Resolves a stored name back to its enum, tolerating a value written by an older build.
  static T? _parse<T extends Enum>(List<T> values, String? name) {
    if (name == null) return null;
    for (final value in values) {
      if (value.name == name) return value;
    }
    return null;
  }
}
