import 'dart:async';

import 'package:verengai/core/constants.dart';
import 'package:verengai/data/repositories/session_repository.dart';

/// Measures how long a document was actually read for.
///
/// The number this produces has to be defensible, because BRD section 24 puts it in front of the
/// user as "reading time". Wall-clock time between opening and closing is not that number: a book
/// left open on the desk overnight is not twelve hours of reading, and neither is a phone locked in
/// a pocket with the reader still on screen.
///
/// So time only accrues while the reader is present:
///
///  - going to the background or locking the screen pauses it, both arriving as lifecycle changes;
///  - five minutes without a single interaction pauses it too, which covers the reader who puts the
///    phone down mid-page without leaving the app;
///  - the total is written every 30 seconds, so a crash costs at most half a minute.
///
/// Pages are counted the same way. A page has to be on screen for a moment and a half before it
/// counts, otherwise scrolling from the contents to chapter nine would register forty pages read in
/// four seconds.
class ReadingSessionTracker {
  ReadingSessionTracker({
    required this.repository,
    required this.documentId,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final SessionRepository repository;
  final int documentId;
  final DateTime Function() _clock;

  int? _sessionId;
  DateTime? _activeSince;
  DateTime? _lastInteraction;
  int _accumulatedSeconds = 0;
  int _startPage = 1;
  int _endPage = 1;
  final Set<int> _countedPages = <int>{};

  Timer? _ticker;
  Timer? _dwellTimer;
  int? _pendingPage;
  bool _closed = false;

  int get accumulatedSeconds => _accumulatedSeconds + _sinceLastAccrual();
  int get pagesRead => _countedPages.length;
  bool get isRunning => _activeSince != null;

  /// Opens a session. Safe to call once per reader.
  Future<void> start({required int page}) async {
    if (_sessionId != null || _closed) return;
    _startPage = page;
    _endPage = page;
    final now = _clock();
    _activeSince = now;
    _lastInteraction = now;
    _sessionId = await repository.start(documentId: documentId, startPage: page);
    _markPageAfterDwell(page);
    _ticker = Timer.periodic(Verengai.sessionTick, (_) => _persist());
  }

  /// Records that the reader did something. Resumes counting if idle time had stopped it.
  void touch() {
    if (_closed) return;
    final now = _clock();
    _lastInteraction = now;
    _activeSince ??= now;
  }

  /// A new page is on screen. It only counts once it has stayed there.
  void onPageChanged(int page) {
    if (_closed) return;
    touch();
    _endPage = page;
    _markPageAfterDwell(page);
  }

  void _markPageAfterDwell(int page) {
    _pendingPage = page;
    _dwellTimer?.cancel();
    _dwellTimer = Timer(Verengai.pageDwell, () {
      if (_pendingPage == page) _countedPages.add(page);
    });
  }

  /// Stops counting without ending the session - the app went to the background.
  void pause() {
    if (_closed) return;
    _accumulatedSeconds += _sinceLastAccrual();
    _activeSince = null;
  }

  /// Starts counting again after [pause].
  void resume() {
    if (_closed || _activeSince != null) return;
    final now = _clock();
    _activeSince = now;
    _lastInteraction = now;
  }

  /// Seconds of reading accrued but not yet folded into the total.
  ///
  /// When the reader has gone idle the accrual stops at their last interaction rather than at now,
  /// and rather than being thrown away altogether: the minutes before they put the phone down were
  /// real reading, the ones after were not.
  int _sinceLastAccrual() {
    final since = _activeSince;
    if (since == null) return 0;

    final now = _clock();
    final last = _lastInteraction ?? since;
    final idle = now.difference(last) >= Verengai.readingIdleTimeout;
    final until = idle ? last : now;

    final seconds = until.difference(since).inSeconds;
    return seconds > 0 ? seconds : 0;
  }

  /// Whether the reader has stopped interacting for long enough to stop the clock.
  bool get _isIdle {
    final last = _lastInteraction;
    if (last == null) return false;
    return _clock().difference(last) >= Verengai.readingIdleTimeout;
  }

  /// Folds elapsed time into the total and writes it.
  Future<void> _persist() async {
    final id = _sessionId;
    if (id == null || _closed) return;

    _accumulatedSeconds += _sinceLastAccrual();
    // Stop the clock once idle, so the dead time is not picked up on the next tick. It restarts on
    // the next interaction.
    _activeSince = _isIdle ? null : _clock();

    await repository.accumulate(
      sessionId: id,
      activeSeconds: _accumulatedSeconds,
      endPage: _endPage,
      pagesRead: _countedPages.length,
    );
  }

  /// Ends the session and writes the final figures.
  Future<void> stop() async {
    if (_closed) return;
    _closed = true;
    _ticker?.cancel();
    _dwellTimer?.cancel();

    _accumulatedSeconds += _sinceLastAccrual();
    _activeSince = null;

    final id = _sessionId;
    if (id == null) return;
    await repository.close(
      sessionId: id,
      activeSeconds: _accumulatedSeconds,
      endPage: _endPage,
      pagesRead: _countedPages.length,
    );
  }

  /// The page the session opened on, kept for tests and diagnostics.
  int get startPage => _startPage;
}
