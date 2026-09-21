import 'package:flutter_test/flutter_test.dart';
import 'package:verengai/domain/services/streak_calculator.dart';

void main() {
  final now = DateTime(2026, 9, 20, 14, 30);
  DateTime day(int d) => DateTime(2026, 9, d);

  test('no reading means no streak', () {
    expect(StreakCalculator.streak(const [], now: now), 0);
  });

  test('counts consecutive days up to today', () {
    expect(
      StreakCalculator.streak([day(20), day(19), day(18), day(17)], now: now),
      4,
    );
  });

  test('stops at the first gap', () {
    // 16th is missing, so the 15th does not extend the run.
    expect(
      StreakCalculator.streak([day(20), day(19), day(17), day(15)], now: now),
      2,
    );
  });

  test('a streak is still alive first thing in the morning', () {
    // Nothing read today yet. Counting from today would report zero and tell the user they had
    // lost a streak they have all day to keep.
    expect(
      StreakCalculator.streak([day(19), day(18), day(17)], now: now),
      3,
    );
  });

  test('two days of silence does end it', () {
    expect(StreakCalculator.streak([day(18), day(17)], now: now), 0);
  });

  test('ignores the time of day', () {
    expect(
      StreakCalculator.streak(
        [DateTime(2026, 9, 20, 23, 59), DateTime(2026, 9, 19, 0, 1)],
        now: now,
      ),
      2,
    );
  });

  test('survives a clock change', () {
    // In most of Europe the clocks go back on 25 October 2026, making that day 25 hours long.
    // Walking back by a fixed 24-hour Duration would land on the 25th twice and lose a day.
    final across = DateTime(2026, 10, 26, 9);
    expect(
      StreakCalculator.streak(
        [DateTime(2026, 10, 26), DateTime(2026, 10, 25), DateTime(2026, 10, 24)],
        now: across,
      ),
      3,
    );
  });

  test('duplicate days count once', () {
    expect(
      StreakCalculator.streak([day(20), day(20), day(19)], now: now),
      2,
    );
  });
}
