import 'dart:async';

import 'package:screen_brightness/screen_brightness.dart';

/// Keeps the screen at a steady brightness for as long as the app is open.
///
/// Adaptive brightness follows the light sensor, so the page dims and brightens as a hand, a lamp
/// or a passing cloud changes the room - a constant small distraction while reading. Pinning this
/// window's brightness stops that, and only for Verengai: the phone's own setting is untouched, and
/// other apps get their automatic brightness back the moment the user switches away.
///
/// Three levels are in play:
///
///  - the **held** level, taken from the phone when the app opens or comes back to the front;
///  - a **document's own** brightness, when one is set, which wins while that document is open;
///  - the phone's own slider. Dragging it changes the held level, so the pull-down control keeps
///    working. On Android 9 and later adaptive brightness does not move that setting, so the
///    sensor still cannot. Some older or heavily customised builds do move it, and there the hold
///    follows them.
///
/// Every platform call is allowed to fail: a missing API must never take the app down with it.
class BrightnessHold {
  BrightnessHold({BrightnessPlatform? platform})
      : _platform = platform ?? const ScreenBrightnessPlatformAdapter();

  final BrightnessPlatform _platform;

  StreamSubscription<double>? _systemChanges;

  /// The level the screen is held at when no document asks for its own.
  double? _held;

  /// A document's own brightness, while one is in force.
  double? _override;

  /// Starts holding the screen at the phone's current level.
  Future<void> start() async {
    _systemChanges ??= _platform.systemChanges.listen(
      (level) {
        _held = level;
        if (_override == null) unawaited(_pin(level));
      },
      onError: (Object _) {},
    );
    await resumed();
  }

  /// Picks the phone's level up again on return, since it may have changed while the app was away.
  Future<void> resumed() async {
    final level = await _guard(_platform.readSystem);
    if (level != null) _held = level;
    await _apply();
  }

  /// A document's own brightness, or null to fall back to the held level.
  ///
  /// Never hands control back to the phone - that would switch adaptive brightness on again.
  Future<void> setOverride(double? value) async {
    _override = value?.clamp(0.0, 1.0);
    await _apply();
  }

  Future<void> _apply() async {
    final level = _override ?? _held;
    if (level != null) await _pin(level);
  }

  Future<void> _pin(double level) => _guard(() => _platform.pin(level));

  Future<void> dispose() async {
    await _systemChanges?.cancel();
    _systemChanges = null;
  }

  static Future<T?> _guard<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on Object {
      return null;
    }
  }
}

/// The few brightness calls [BrightnessHold] needs, so tests can stand in for the platform.
abstract interface class BrightnessPlatform {
  Future<double> readSystem();
  Stream<double> get systemChanges;
  Future<void> pin(double level);
}

class ScreenBrightnessPlatformAdapter implements BrightnessPlatform {
  const ScreenBrightnessPlatformAdapter();

  @override
  Future<double> readSystem() => ScreenBrightness.instance.system;

  @override
  Stream<double> get systemChanges => ScreenBrightness.instance.onSystemScreenBrightnessChanged;

  @override
  Future<void> pin(double level) =>
      ScreenBrightness.instance.setApplicationScreenBrightness(level.clamp(0.0, 1.0));
}
