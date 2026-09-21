import 'package:drift/drift.dart';

import 'package:verengai/data/db/app_database.dart';
import 'package:verengai/data/db/tables/preferences.dart';

part 'preference_dao.g.dart';

@DriftAccessor(tables: [Preferences])
class PreferenceDao extends DatabaseAccessor<AppDatabase> with _$PreferenceDaoMixin {
  PreferenceDao(super.db);

  Stream<String?> watch(String key) =>
      (select(preferences)..where((p) => p.key.equals(key)))
          .map((row) => row.value)
          .watchSingleOrNull();

  Future<String?> read(String key) async {
    final row =
        await (select(preferences)..where((p) => p.key.equals(key))).getSingleOrNull();
    return row?.value;
  }

  Future<void> write(String key, String value) => into(preferences).insertOnConflictUpdate(
        PreferencesCompanion.insert(key: key, value: value),
      );

  Future<int> remove(String key) =>
      (delete(preferences)..where((p) => p.key.equals(key))).go();
}
