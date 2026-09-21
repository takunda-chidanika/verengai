import 'dart:async';

/// Collapses a burst of calls into one.
///
/// Scrolling fires continuously; writing every frame to SQLite would be pointless churn. The
/// [flush] escape hatch matters as much as the delay: when the app is going to the background there
/// is no time to wait out a timer, so the pending work has to run immediately.
class Debouncer {
  Debouncer(this.delay);

  final Duration delay;
  Timer? _timer;
  void Function()? _pending;

  bool get hasPending => _pending != null;

  void run(void Function() action) {
    _pending = action;
    _timer?.cancel();
    _timer = Timer(delay, flush);
  }

  /// Runs any pending action now.
  void flush() {
    _timer?.cancel();
    _timer = null;
    final action = _pending;
    _pending = null;
    action?.call();
  }

  /// Drops any pending action without running it.
  void cancel() {
    _timer?.cancel();
    _timer = null;
    _pending = null;
  }

  void dispose() => cancel();
}
