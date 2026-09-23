import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// What the system says about the battery.
class BatteryStatus {
  const BatteryStatus({required this.percent, required this.charging});

  final int percent;
  final bool charging;
}

/// The Dart half of `BatteryChannel.kt`.
///
/// Returns null rather than throwing when the level cannot be read. A missing battery figure should
/// cost the reader the figure, not the page.
class BatteryChannel {
  const BatteryChannel();

  static const _channel = MethodChannel('zw.co.chidanika.verengai/battery');

  Future<BatteryStatus?> level() async {
    try {
      final raw = await _channel.invokeMapMethod<String, Object?>('level');
      final percent = raw?['percent'];
      if (percent is! int) return null;
      return BatteryStatus(
        percent: percent.clamp(0, 100),
        charging: raw?['charging'] == true,
      );
    } on MissingPluginException {
      // Host tests and any non-Android target.
      return null;
    } on PlatformException catch (error) {
      debugPrint('Verengai: could not read the battery level: ${error.message}');
      return null;
    }
  }
}
