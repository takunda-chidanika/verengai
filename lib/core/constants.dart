/// Tunable values that several layers agree on.
abstract final class Verengai {
  static const appName = 'Verengai';
  static const tagline = 'Read. Remember. Continue.';

  /// Shown on the About screen. Must match `version:` in pubspec.yaml; a test holds them together.
  static const version = '1.0.6';
  static const copyright = '\u00a9 2026 Takunda Chidanika. Released under the MIT License.';
  static const sourceUrl = 'github.com/takunda-chidanika/verengai';

  /// How long scrolling must be still before the position is written.
  ///
  /// Long enough that a flick through twenty pages is one write rather than twenty; short enough
  /// that the most a crash can cost is the tail of a single gesture.
  static const positionDebounce = Duration(milliseconds: 600);

  /// How often a live reading session writes its accumulated time.
  static const sessionTick = Duration(seconds: 30);

  /// Time without interaction after which reading is no longer counted.
  static const readingIdleTimeout = Duration(minutes: 5);

  /// How long a page must be on screen before it counts as read.
  ///
  /// Without this, scrolling from the contents page to chapter nine would register as forty pages
  /// read in four seconds.
  static const pageDwell = Duration(milliseconds: 1500);

  /// Seconds of reading in a day before the day counts towards a streak.
  static const streakMinimumSeconds = 60;

  /// How long the reader's chrome stays up before hiding itself again.
  static const chromeAutoHide = Duration(seconds: 3);

  /// Cap on PDFium's decoded page cache. Keeps large scanned books from exhausting memory.
  static const maxPageCacheBytes = 64 * 1024 * 1024;
}
