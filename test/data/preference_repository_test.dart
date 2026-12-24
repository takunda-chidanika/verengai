import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:verengai/data/db/app_database.dart';
import 'package:verengai/data/repositories/preference_repository.dart';
import 'package:verengai/domain/models/enums.dart';

void main() {
  late AppDatabase db;
  late PreferenceRepository preferences;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    preferences = PreferenceRepository(db);
  });

  tearDown(() => db.close());

  test('the app theme is sepia until one is chosen', () async {
    expect(await preferences.watchAppTheme().first, AppThemeMode.sepia);
  });

  test('a chosen theme wins over the default', () async {
    for (final mode in AppThemeMode.values) {
      await preferences.setAppTheme(mode);
      expect(await preferences.watchAppTheme().first, mode);
    }
  });
}
