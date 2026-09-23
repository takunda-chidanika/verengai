import 'package:flutter_test/flutter_test.dart';
import 'package:verengai/core/platform/battery_channel.dart';
import 'package:verengai/features/reader/widgets/reading_status.dart';

void main() {
  final now = DateTime(2026, 9, 23, 21, 38);

  test('shows the time and the battery', () {
    final status = readingStatusText(
      now: now,
      battery: const BatteryStatus(percent: 74, charging: false),
    );

    expect(status.label, '21:38  ·  74%');
    expect(status.low, isFalse);
    expect(status.charging, isFalse);
  });

  test('pads the clock', () {
    final status = readingStatusText(
      now: DateTime(2026, 9, 23, 9, 5),
      battery: const BatteryStatus(percent: 50, charging: false),
    );

    expect(status.label, startsWith('09:05'));
  });

  test('shows the clock alone when the battery cannot be read', () {
    // The alternative is "null%", which is worse than saying nothing.
    final status = readingStatusText(now: now, battery: null);

    expect(status.label, '21:38');
    expect(status.low, isFalse);
  });

  group('low battery', () {
    test('flags at the threshold and below', () {
      for (final percent in [20, 15, 1]) {
        final status = readingStatusText(
          now: now,
          battery: BatteryStatus(percent: percent, charging: false),
        );
        expect(status.low, isTrue, reason: '$percent% should read as low');
      }
    });

    test('does not flag above it', () {
      final status = readingStatusText(
        now: now,
        battery: const BatteryStatus(percent: 21, charging: false),
      );
      expect(status.low, isFalse);
    });

    test('is not flagged while charging', () {
      // A phone on charge at 8% is not a problem the reader needs to colour red.
      final status = readingStatusText(
        now: now,
        battery: const BatteryStatus(percent: 8, charging: true),
      );

      expect(status.low, isFalse);
      expect(status.charging, isTrue);
    });
  });
}
