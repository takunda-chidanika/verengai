import 'dart:async';

import 'package:flutter/material.dart';
import 'package:verengai/core/platform/battery_channel.dart';
import 'package:verengai/core/utils/date_format.dart';

/// Below this, the number is the reason you are looking.
const kLowBattery = 20;

/// What the readout says, worked out separately from how it looks.
typedef ReadingStatusText = ({String label, bool low, bool charging});

/// Builds the line shown in the corner of the reader.
///
/// Pure, so the awkward parts - an unknown battery level, the low threshold - can be tested without
/// a device or a clock.
ReadingStatusText readingStatusText({
  required DateTime now,
  required BatteryStatus? battery,
}) {
  final time = DateFormatting.time(now);
  if (battery == null) {
    // The system would not say. Show the clock rather than "null%".
    return (label: time, low: false, charging: false);
  }
  return (
    label: '$time  ·  ${battery.percent}%',
    low: battery.percent <= kLowBattery && !battery.charging,
    charging: battery.charging,
  );
}

/// The clock and battery, in the corner of the page.
///
/// The reader hides the system bars so the page gets the whole screen, which takes the clock and the
/// battery indicator with it. This hands them back without giving up a strip of the page - it is a
/// corner, at low contrast, and it is always there because having to tap to see the time would
/// defeat the point of showing it.
class ReadingStatus extends StatefulWidget {
  const ReadingStatus({super.key, this.channel = const BatteryChannel()});

  final BatteryChannel channel;

  @override
  State<ReadingStatus> createState() => _ReadingStatusState();
}

class _ReadingStatusState extends State<ReadingStatus> {
  Timer? _tick;
  DateTime _now = DateTime.now();
  BatteryStatus? _battery;

  @override
  void initState() {
    super.initState();
    _refresh();
    _scheduleNextMinute();
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  /// Fires on the minute rather than sixty seconds after the reader happened to open, so the
  /// displayed time changes when the real one does.
  void _scheduleNextMinute() {
    final now = DateTime.now();
    final next = DateTime(now.year, now.month, now.day, now.hour, now.minute)
        .add(const Duration(minutes: 1));
    _tick?.cancel();
    _tick = Timer(next.difference(now), () {
      _refresh();
      _scheduleNextMinute();
    });
  }

  Future<void> _refresh() async {
    // Read on the same tick as the clock. A level that moves a percent every few minutes does not
    // need a subscription.
    final battery = await widget.channel.level();
    if (!mounted) return;
    setState(() {
      _now = DateTime.now();
      _battery = battery;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final status = readingStatusText(now: _now, battery: _battery);

    final colour = status.low
        ? theme.colorScheme.error
        : theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.7);

    return Align(
      alignment: Alignment.bottomLeft,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.only(left: 16, bottom: 10),
          child: Semantics(
            // Spelled out, because "21:38 · 74%" read character by character is noise.
            label: _spoken(status, _battery),
            excludeSemantics: true,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (status.charging) ...[
                  Icon(Icons.bolt, size: 13, color: colour),
                  const SizedBox(width: 2),
                ],
                Text(
                  status.label,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colour,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static String _spoken(ReadingStatusText status, BatteryStatus? battery) {
    final time = status.label.split('  ·  ').first;
    if (battery == null) return time;
    final charge = battery.charging ? ', charging' : '';
    return '$time, battery ${battery.percent} per cent$charge';
  }
}
