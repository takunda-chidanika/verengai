/// Date and time formatting.
///
/// Hand-rolled rather than pulling in `intl`: the app is English-only and needs exactly three
/// formats, so a package and its locale data would be a lot of weight for forty lines.
abstract final class DateFormatting {
  static const _months = <String>[
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December',
  ];

  /// "20 September 2026"
  static String longDate(DateTime date) =>
      '${date.day} ${_months[date.month - 1]} ${date.year}';

  /// "18:42"
  static String time(DateTime date) =>
      '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';

  /// "Today", "Yesterday", or the long date - the headers in the reading history.
  static String dayHeading(DateTime date, {DateTime? now}) {
    final today = _dateOnly(now ?? DateTime.now());
    final day = _dateOnly(date);
    final difference = today.difference(day).inDays;
    return switch (difference) {
      0 => 'Today',
      1 => 'Yesterday',
      _ => longDate(date),
    };
  }

  /// "4h 32m", "32m", or "45s" for anything under a minute.
  static String duration(int seconds) {
    if (seconds < 60) return '${seconds}s';
    final hours = seconds ~/ 3600;
    final minutes = (seconds % 3600) ~/ 60;
    if (hours == 0) return '${minutes}m';
    return '${hours}h ${minutes}m';
  }

  /// Relative wording for the library: "Today", "Yesterday", "3 days ago", then the date.
  static String relativeDay(DateTime date, {DateTime? now}) {
    final today = _dateOnly(now ?? DateTime.now());
    final difference = today.difference(_dateOnly(date)).inDays;
    return switch (difference) {
      0 => 'Today',
      1 => 'Yesterday',
      < 7 => '$difference days ago',
      _ => longDate(date),
    };
  }

  static DateTime _dateOnly(DateTime value) => DateTime(value.year, value.month, value.day);
}
