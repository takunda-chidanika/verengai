import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:verengai/domain/services/brightness_hold.dart';

/// Stands in for the platform: records every pin, and lets a test move the phone's own level.
class _FakePlatform implements BrightnessPlatform {
  _FakePlatform(this.system);

  double system;
  final pins = <double>[];
  final _changes = StreamController<double>.broadcast();

  void userDragsSlider(double level) {
    system = level;
    _changes.add(level);
  }

  @override
  Future<double> readSystem() async => system;

  @override
  Stream<double> get systemChanges => _changes.stream;

  @override
  Future<void> pin(double level) async => pins.add(level);
}

/// A platform whose every call fails, as on a device without the API.
class _BrokenPlatform implements BrightnessPlatform {
  @override
  Future<double> readSystem() => Future.error(UnsupportedError('no brightness'));

  @override
  Stream<double> get systemChanges => Stream.error(UnsupportedError('no brightness'));

  @override
  Future<void> pin(double level) => Future.error(UnsupportedError('no brightness'));
}

void main() {
  test('starts by pinning the phone\'s current level', () async {
    final platform = _FakePlatform(0.42);
    final hold = BrightnessHold(platform: platform);

    await hold.start();

    expect(platform.pins, [0.42]);
    await hold.dispose();
  });

  test('follows the phone\'s own slider when no document has a level', () async {
    final platform = _FakePlatform(0.4);
    final hold = BrightnessHold(platform: platform);
    await hold.start();

    platform.userDragsSlider(0.7);
    await pumpEventQueue();

    expect(platform.pins.last, 0.7);
    await hold.dispose();
  });

  test('a document\'s own level wins over the phone\'s slider', () async {
    final platform = _FakePlatform(0.4);
    final hold = BrightnessHold(platform: platform);
    await hold.start();

    await hold.setOverride(0.3);
    platform.userDragsSlider(0.9);
    await pumpEventQueue();

    expect(platform.pins.last, 0.3, reason: 'the document asked for 0.3');
    await hold.dispose();
  });

  test('clearing a document\'s level returns to the held level, not to auto', () async {
    final platform = _FakePlatform(0.4);
    final hold = BrightnessHold(platform: platform);
    await hold.start();

    await hold.setOverride(0.3);
    platform.userDragsSlider(0.6);
    await pumpEventQueue();
    await hold.setOverride(null);

    // The slider moved while the document was open; the held level kept up with it.
    expect(platform.pins.last, 0.6);
    await hold.dispose();
  });

  test('re-reads the phone\'s level on return to the app', () async {
    final platform = _FakePlatform(0.4);
    final hold = BrightnessHold(platform: platform);
    await hold.start();

    platform.system = 0.8; // changed elsewhere while Verengai was in the background
    await hold.resumed();

    expect(platform.pins.last, 0.8);
    await hold.dispose();
  });

  test('keeps a document\'s level through a return to the app', () async {
    final platform = _FakePlatform(0.4);
    final hold = BrightnessHold(platform: platform);
    await hold.start();
    await hold.setOverride(0.25);

    platform.system = 0.8;
    await hold.resumed();

    expect(platform.pins.last, 0.25);
    await hold.dispose();
  });

  test('clamps a document\'s level into range', () async {
    final platform = _FakePlatform(0.4);
    final hold = BrightnessHold(platform: platform);
    await hold.start();

    await hold.setOverride(1.7);

    expect(platform.pins.last, 1.0);
    await hold.dispose();
  });

  test('a device without the API does not throw', () async {
    final hold = BrightnessHold(platform: _BrokenPlatform());

    await hold.start();
    await hold.setOverride(0.5);
    await hold.resumed();
    await pumpEventQueue();
    await hold.dispose();
  });
}
