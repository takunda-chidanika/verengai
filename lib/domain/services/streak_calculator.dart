/// Counts consecutive days of reading.
///
/// Two decisions worth stating. A day only counts once it carries real reading time - the query
/// that feeds this applies the threshold - so opening a document by accident does not prop up a
/// streak. And the count starts from *yesterday* when today has nothing yet, because a streak that
/// reads as broken at eight in the morning is telling the user something untrue.
abstract final class StreakCalculator {
  /// [readingDays] are the local dates on which the user read, in any order.
  static int streak(Iterable<DateTime> readingDays, {DateTime? now}) {
    if (readingDays.isEmpty) return 0;

    final days = readingDays.map(dateOnly).toSet();
    final today = dateOnly(now ?? DateTime.now());

    var cursor = today;
    if (!days.contains(cursor)) {
      cursor = previousDay(cursor);
      if (!days.contains(cursor)) return 0;
    }

    var count = 0;
    while (days.contains(cursor)) {
      count++;
      cursor = previousDay(cursor);
    }
    return count;
  }

  /// Strips the time of day.
  static DateTime dateOnly(DateTime value) => DateTime(value.year, value.month, value.day);

  /// The day before [date].
  ///
  /// Built from the calendar fields rather than by subtracting 24 hours: on the day a clock change
  /// makes 23 or 25 hours long, subtracting a fixed Duration lands on the same date or skips one,
  /// and the streak silently breaks.
  static DateTime previousDay(DateTime date) =>
      DateTime(date.year, date.month, date.day - 1);
}
