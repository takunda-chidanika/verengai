import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:verengai/core/platform/dnd_channel.dart';
import 'package:verengai/data/db/app_database.dart';
import 'package:verengai/data/repositories/preference_repository.dart';
import 'package:verengai/domain/services/focus_mode.dart';

/// Stands in for Android's notification manager.
class FakeDnd implements DndChannel {
  FakeDnd({this.access = true, this.filter = InterruptionFilter.all});

  bool access;
  int filter;
  bool refuseWrites = false;
  int writes = 0;
  int settingsOpened = 0;

  @override
  Future<bool> hasAccess() async => access;

  @override
  Future<void> openAccessSettings() async => settingsOpened++;

  @override
  Future<int?> currentFilter() async => access ? filter : null;

  @override
  Future<bool> setFilter(int value) async {
    if (!access || refuseWrites) return false;
    writes++;
    filter = value;
    return true;
  }
}

void main() {
  late AppDatabase db;
  late PreferenceRepository preferences;
  late FakeDnd dnd;

  FocusMode build() => FocusMode(preferences: preferences, channel: dnd);

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    preferences = PreferenceRepository(db);
    dnd = FakeDnd();
  });

  tearDown(() => db.close());

  group('engaging', () {
    test('does nothing unless the user asked for it', () async {
      final focus = build();

      expect(await focus.engage(), isFalse);
      expect(dnd.filter, InterruptionFilter.all);
      expect(focus.isEngaged, isFalse);
    });

    test('silences notifications when enabled and allowed', () async {
      await preferences.setSilenceWhileReading(true);
      final focus = build();

      expect(await focus.engage(), isTrue);
      expect(dnd.filter, InterruptionFilter.priority);
      expect(focus.isEngaged, isTrue);
    });

    test('never silences alarms', () async {
      await preferences.setSilenceWhileReading(true);
      await build().engage();

      expect(
        dnd.filter,
        isNot(InterruptionFilter.none),
        reason: 'a reading app must not be able to make someone miss an alarm',
      );
    });

    test('does nothing without Do Not Disturb access', () async {
      await preferences.setSilenceWhileReading(true);
      dnd.access = false;
      final focus = build();

      expect(await focus.engage(), isFalse);
      expect(focus.isEngaged, isFalse);
      expect(await preferences.pendingDndRestore(), isNull);
    });

    test("leaves the user's own Do Not Disturb alone", () async {
      // Already in Do Not Disturb by their own choice. Taking it over would mean handing back the
      // wrong state when the reader closes.
      await preferences.setSilenceWhileReading(true);
      dnd.filter = InterruptionFilter.priority;
      final focus = build();

      expect(await focus.engage(), isFalse);
      expect(focus.isEngaged, isFalse);
      expect(await preferences.pendingDndRestore(), isNull);
    });

    test('leaves no record behind if the write is refused', () async {
      await preferences.setSilenceWhileReading(true);
      dnd.refuseWrites = true;
      final focus = build();

      expect(await focus.engage(), isFalse);
      expect(
        await preferences.pendingDndRestore(),
        isNull,
        reason: 'a stale flag would make the next launch restore something never changed',
      );
    });

    test('engaging twice changes the filter once', () async {
      await preferences.setSilenceWhileReading(true);
      final focus = build();

      await focus.engage();
      await focus.engage();

      expect(dnd.writes, 1);
    });
  });

  group('releasing', () {
    test('puts the filter back exactly as it was', () async {
      await preferences.setSilenceWhileReading(true);
      final focus = build();
      await focus.engage();

      await focus.release();

      expect(dnd.filter, InterruptionFilter.all);
      expect(focus.isEngaged, isFalse);
      expect(await preferences.pendingDndRestore(), isNull);
    });

    test('is harmless when nothing was engaged', () async {
      final focus = build();

      await focus.release();

      expect(dnd.writes, 0);
      expect(dnd.filter, InterruptionFilter.all);
    });

    test('survives access being revoked mid-session', () async {
      await preferences.setSilenceWhileReading(true);
      final focus = build();
      await focus.engage();

      // The user revoked the access in Settings while reading.
      dnd.access = false;

      await expectLater(focus.release(), completes);
      expect(focus.isEngaged, isFalse);
    });
  });

  group('recovery after a crash', () {
    test('restores a filter left changed by a crash', () async {
      await preferences.setSilenceWhileReading(true);
      await build().engage();
      expect(dnd.filter, InterruptionFilter.priority);

      // The process dies here: release() never runs. A fresh launch picks it up.
      final recovered = await build().recoverIfNeeded();

      expect(recovered, isTrue);
      expect(dnd.filter, InterruptionFilter.all);
      expect(await preferences.pendingDndRestore(), isNull);
    });

    test('does nothing on an ordinary launch', () async {
      expect(await build().recoverIfNeeded(), isFalse);
      expect(dnd.writes, 0);
    });

    test('clears the flag even when access has since been revoked', () async {
      await preferences.setSilenceWhileReading(true);
      await build().engage();
      dnd.access = false;

      expect(await build().recoverIfNeeded(), isTrue);
      expect(
        await preferences.pendingDndRestore(),
        isNull,
        reason: 'retrying forever would be worse than giving up; the user can reset it themselves',
      );
    });

    test('does not fire twice for the same crash', () async {
      await preferences.setSilenceWhileReading(true);
      await build().engage();

      expect(await build().recoverIfNeeded(), isTrue);
      expect(await build().recoverIfNeeded(), isFalse);
    });
  });
}
