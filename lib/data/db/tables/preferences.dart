import 'package:drift/drift.dart';

/// App-level settings as key/value text.
///
/// Deliberately a table rather than shared_preferences: one storage engine means one thing to back
/// up, one thing to reason about at startup, and no second async initialisation before first paint.
@DataClassName('Preference')
class Preferences extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column<Object>> get primaryKey => {key};
}
