import '../../domain/models/enums.dart';
import '../db/app_database.dart';

/// App-wide settings, as opposed to the per-document ones in [ReadingStateRepository].
class PreferenceRepository {
  PreferenceRepository(this._db);

  final AppDatabase _db;

  static const _appTheme = 'app_theme';
  static const _libraryView = 'library_view';
  static const _librarySort = 'library_sort';
  static const _keepScreenOn = 'keep_screen_on';

  Stream<AppThemeMode> watchAppTheme() => _db.preferenceDao
      .watch(_appTheme)
      .map((v) => _parse(AppThemeMode.values, v) ?? AppThemeMode.system);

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

  /// Resolves a stored name back to its enum, tolerating a value written by an older build.
  static T? _parse<T extends Enum>(List<T> values, String? name) {
    if (name == null) return null;
    for (final value in values) {
      if (value.name == name) return value;
    }
    return null;
  }
}
