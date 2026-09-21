import 'package:flutter_test/flutter_test.dart';
import 'package:verengai/core/utils/date_format.dart';

void main() {
  final now = DateTime(2026, 9, 20, 18, 42);

  test('formats a long date the way the details screen shows it', () {
    expect(DateFormatting.longDate(DateTime(2026, 9, 20)), '20 September 2026');
  });

  test('pads the clock', () {
    expect(DateFormatting.time(DateTime(2026, 9, 20, 9, 5)), '09:05');
    expect(DateFormatting.time(now), '18:42');
  });

  test('heads history groups with Today and Yesterday', () {
    expect(DateFormatting.dayHeading(now, now: now), 'Today');
    expect(
      DateFormatting.dayHeading(DateTime(2026, 9, 19, 21, 3), now: now),
      'Yesterday',
    );
    expect(
      DateFormatting.dayHeading(DateTime(2026, 9, 1), now: now),
      '1 September 2026',
    );
  });

  test('formats reading durations', () {
    expect(DateFormatting.duration(45), '45s');
    expect(DateFormatting.duration(32 * 60), '32m');
    expect(DateFormatting.duration(4 * 3600 + 32 * 60), '4h 32m');
  });

  test('describes recent days relatively, then falls back to the date', () {
    expect(DateFormatting.relativeDay(DateTime(2026, 9, 17), now: now), '3 days ago');
    expect(DateFormatting.relativeDay(DateTime(2026, 8, 17), now: now), '17 August 2026');
  });
}
