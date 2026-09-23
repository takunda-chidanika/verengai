import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:pdfrx/pdfrx.dart';

import 'package:verengai/core/constants.dart';
import 'package:verengai/data/repositories/reading_state_repository.dart';
import 'package:verengai/domain/models/reading_snapshot.dart';
import 'package:verengai/domain/services/reading_position.dart';

/// Keeps the stored reading position in step with what the reader is actually looking at.
///
/// This is the mechanism behind the product's central promise: close the app, come back days later,
/// and carry on from the same place. The difficulty is not capturing the position but choosing when
/// to write it - too eager and every frame of a scroll hits SQLite, too lazy and Android kills the
/// process with the last minute of reading unsaved.
///
/// The compromise, earliest first:
///
/// 1. **Crossing a page writes immediately.** It is the change a reader would most notice losing.
/// 2. **Scrolling and zooming settle for 600 ms.** A flick through twenty pages becomes one write.
/// 3. **`inactive` flushes.** This is Android's *first* warning - it arrives before `paused` on an
///    incoming call, the recents switcher or the lock button, and well before the process may be
///    killed in the background.
/// 4. **Disposal flushes**, for an ordinary press of the back button.
///
/// Worst case, a native crash with no lifecycle callback at all loses the tail of one gesture within
/// the current page. A page change is never lost.
class ReadingStateRecorder with WidgetsBindingObserver {
  ReadingStateRecorder({
    required this.repository,
    required this.controller,
    required this.documentId,
  }) {
    controller.addListener(_onViewChanged);
    WidgetsBinding.instance.addObserver(this);
  }

  final ReadingStateRepository repository;
  final PdfViewerController controller;
  final int documentId;

  Timer? _timer;
  ReadingSnapshot? _pending;
  ReadingSnapshot? _lastWritten;

  /// Suppresses capture while the viewer is being moved by us rather than by the reader.
  bool _suspended = false;

  bool _disposed = false;

  /// The last position known to be on screen, whether or not it has been written yet.
  ReadingSnapshot? get current => _pending ?? _lastWritten;

  /// Reads the viewport, or null if the viewer is not ready to be asked.
  ReadingSnapshot? capture() {
    if (!controller.isReady) return null;
    final page = controller.pageNumber;
    if (page == null) return null;

    final layouts = controller.layout.pageLayouts;
    if (page < 1 || page > layouts.length) return null;

    return ReadingPosition.capture(
      documentId: documentId,
      pageNumber: page,
      pageRect: layouts[page - 1],
      visibleRect: controller.visibleRect,
      viewWidth: controller.viewSize.width,
      documentWidth: controller.layout.documentSize.width,
      currentZoom: controller.currentZoom,
    );
  }

  void _onViewChanged() {
    if (_suspended || _disposed) return;
    final snapshot = capture();
    if (snapshot == null || snapshot == _lastWritten) return;

    _pending = snapshot;
    _timer?.cancel();
    _timer = Timer(Verengai.positionDebounce, flush);
  }

  /// Called when the viewer reports a new page. Writes at once rather than waiting out the debounce.
  void onPageChanged() {
    if (_suspended || _disposed) return;
    _pending = capture() ?? _pending;
    flush();
  }

  /// Writes any pending position now.
  Future<void> flush() async {
    _timer?.cancel();
    _timer = null;
    final snapshot = _pending;
    if (snapshot == null) return;
    _pending = null;
    _lastWritten = snapshot;
    await repository.save(snapshot);
  }

  /// Puts the reader back where they were. Called once the viewer is ready, and again after a
  /// rotation has relaid the document out.
  Future<void> restore(ReadingSnapshot snapshot) async {
    if (!controller.isReady) return;
    final layouts = controller.layout.pageLayouts;
    final index = (snapshot.pageNumber - 1).clamp(0, layouts.length - 1);
    final pageRect = layouts[index];

    _suspended = true;
    try {
      await controller.goToPosition(
        documentOffset: ReadingPosition.offsetFor(snapshot, pageRect),
        zoom: ReadingPosition.zoomFor(
          snapshot,
          documentWidth: controller.layout.documentSize.width,
          viewWidth: controller.viewSize.width,
        ),
        duration: Duration.zero,
      );
      _lastWritten = snapshot;
    } finally {
      _suspended = false;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.inactive:
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
      case AppLifecycleState.detached:
        unawaited(flush());
      case AppLifecycleState.resumed:
        break;
    }
  }

  @override
  void didChangeMetrics() {
    // Rotating or folding the device relays the whole document out, which moves the viewport to an
    // arbitrary place. Re-applying the last known position after the new layout settles is what
    // makes a rotation feel like nothing happened.
    final snapshot = current;
    if (snapshot == null || _disposed) return;

    _suspended = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (_disposed) return;
      try {
        await restore(snapshot);
      } finally {
        _suspended = false;
      }
    });
  }

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    controller.removeListener(_onViewChanged);
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _timer = null;

    // Flushed after detaching, so an ordinary back press still saves the last position.
    final snapshot = _pending;
    if (snapshot != null) {
      _pending = null;
      _lastWritten = snapshot;
      await repository.save(snapshot);
    }
  }
}
