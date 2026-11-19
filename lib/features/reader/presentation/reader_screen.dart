import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:screen_brightness/screen_brightness.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import 'package:verengai/core/constants.dart';
import 'package:verengai/core/theme/app_theme.dart';
import 'package:verengai/core/theme/reader_theme.dart';
import 'package:verengai/core/utils/pdf_geometry.dart';
import 'package:verengai/core/widgets/confirm_dialog.dart';
import 'package:verengai/data/db/app_database.dart';
import 'package:verengai/data/providers.dart';
import 'package:verengai/data/repositories/preference_repository.dart';
import 'package:verengai/domain/models/enums.dart';
import 'package:verengai/domain/services/reading_session_tracker.dart';
import 'package:verengai/domain/services/reading_state_recorder.dart';
import 'package:verengai/features/document/providers/document_providers.dart';
import 'package:verengai/features/library/providers/folder_providers.dart';
import 'package:verengai/features/settings/providers/settings_providers.dart';
import 'package:verengai/features/reader/providers/reader_providers.dart';
import 'package:verengai/features/reader/widgets/highlight_painter.dart';
import 'package:verengai/features/reader/widgets/page_layouts.dart';
import 'package:verengai/features/reader/widgets/reader_clamp.dart';
import 'package:verengai/features/reader/widgets/contents_sheet.dart';
import 'package:verengai/features/reader/widgets/reader_chrome.dart';
import 'package:verengai/features/reader/widgets/remove_highlight_sheet.dart';
import 'package:verengai/features/reader/widgets/reader_orientation.dart';
import 'package:verengai/features/reader/widgets/reader_settings_sheet.dart';
import 'package:verengai/features/reader/widgets/reading_status.dart';
import 'package:verengai/features/reader/widgets/search_panel.dart';
import 'package:verengai/features/reader/widgets/selection_toolbar.dart';

/// The reading surface.
///
/// BRD section 14 asks for maximum reading area with minimum interference, so the page fills the
/// screen, the system bars are hidden, and the controls stay out of the way until tapped for.
class ReaderScreen extends ConsumerStatefulWidget {
  const ReaderScreen({super.key, required this.documentId, this.initialPage});

  final int documentId;

  /// Set when arriving from a bookmark or a search result.
  final int? initialPage;

  @override
  ConsumerState<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends ConsumerState<ReaderScreen> with WidgetsBindingObserver {
  final _controller = PdfViewerController();

  ReadingStateRecorder? _recorder;
  ReadingSessionTracker? _tracker;
  PdfTextSearcher? _searcher;

  /// Null until the outline has loaded; empty when the PDF simply has none.
  List<PdfOutlineNode>? _outline;
  bool _searchOpen = false;
  bool _hasSelection = false;
  Timer? _chromeTimer;
  bool _chromeVisible = true;
  bool _restored = false;
  int _currentPage = 1;
  int _totalPages = 0;
  OrientationLock _appliedOrientation = OrientationLock.auto;
  double? _appliedBrightness;

  @override
  void initState() {
    super.initState();
    // A reader that lets the screen time out mid-paragraph is a reader people stop trusting.
    WakelockPlus.enable();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    WidgetsBinding.instance.addObserver(this);
    // Hiding the system bars only removes the status bar; a message still slides a banner over the
    // page. This is what actually stops it, when the user has asked for it and granted the access.
    unawaited(ref.read(focusModeProvider).engage());
    // Scrolling counts as the reader being present just as much as tapping does; without this a
    // long page read slowly would be judged idle.
    _controller.addListener(_onReaderActivity);
    _scheduleHide();
  }

  @override
  void dispose() {
    _chromeTimer?.cancel();
    _controller.removeListener(_onReaderActivity);
    WidgetsBinding.instance.removeObserver(this);
    _searcher?.dispose();
    unawaited(_tracker?.stop());
    unawaited(ref.read(focusModeProvider).release());
    // Detached and flushed before the widget goes, so an ordinary back press still saves.
    unawaited(_recorder?.dispose());
    if (_appliedBrightness != null) {
      unawaited(ScreenBrightness.instance.resetApplicationScreenBrightness());
    }
    WakelockPlus.disable();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    SystemChrome.setPreferredOrientations(DeviceOrientation.values);
    super.dispose();
  }

  void _onReaderActivity() => _tracker?.touch();

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.inactive:
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
      case AppLifecycleState.detached:
        // Locking the screen arrives here too, which is how time in a pocket is kept out of the
        // reading total.
        _tracker?.pause();
        // Leaving the app means you are not reading, and a phone left silent by an app that is no
        // longer in front of you is a bug with no visible cause.
        unawaited(ref.read(focusModeProvider).release());
      case AppLifecycleState.resumed:
        _tracker?.resume();
        unawaited(ref.read(focusModeProvider).engage());
    }
  }

  // --- chrome ----------------------------------------------------------------------------------

  void _scheduleHide() {
    _chromeTimer?.cancel();
    _chromeTimer = Timer(Verengai.chromeAutoHide, () {
      if (mounted) setState(() => _chromeVisible = false);
    });
  }

  void _showChrome() {
    setState(() => _chromeVisible = true);
    _scheduleHide();
  }

  void _toggleChrome() {
    _chromeTimer?.cancel();
    setState(() => _chromeVisible = !_chromeVisible);
    if (_chromeVisible) _scheduleHide();
  }

  // --- viewer callbacks ------------------------------------------------------------------------

  Future<void> _onViewerReady(PdfDocument document, PdfViewerController controller) async {
    _totalPages = document.pages.length;
    _currentPage = controller.pageNumber ?? 1;

    // The page count is only knowable once the document is open, and progress depends on it.
    final known = ref.read(readerDocumentProvider(widget.documentId)).value?.totalPages ?? 0;
    if (known != _totalPages) {
      ref.read(documentRepositoryProvider).setTotalPages(widget.documentId, _totalPages);
    }

    _searcher ??= PdfTextSearcher(controller);

    // The table of contents, where the document carries one. Loaded once per open; a PDF without an
    // outline returns an empty list rather than failing.
    unawaited(
      document.loadOutline().then((outline) {
        if (mounted) setState(() => _outline = outline);
      }).onError<Object>((_, _) {
        // A damaged or unusual outline should cost the contents tab, not the whole reader.
        if (mounted) setState(() => _outline = const <PdfOutlineNode>[]);
      }),
    );

    final tracker = _tracker ??= ReadingSessionTracker(
      repository: ref.read(sessionRepositoryProvider),
      documentId: widget.documentId,
    );
    unawaited(tracker.start(page: _currentPage));

    final recorder = _recorder ??= ReadingStateRecorder(
      repository: ref.read(readingStateRepositoryProvider),
      controller: controller,
      documentId: widget.documentId,
    );

    // An explicit page - from a bookmark or a search hit - beats the saved position; otherwise put
    // the reader back exactly where they were, down to the scroll offset and zoom.
    final target = widget.initialPage;
    if (target != null && target >= 1 && target <= _totalPages) {
      await controller.goToPage(pageNumber: target, duration: Duration.zero);
    } else {
      final saved = await ref.read(readingStateRepositoryProvider).load(widget.documentId);
      if (saved != null) await recorder.restore(saved);
    }

    if (mounted) {
      setState(() {
        _restored = true;
        _currentPage = controller.pageNumber ?? _currentPage;
      });
    }
  }

  void _onPageChanged(int? page) {
    _recorder?.onPageChanged();
    if (page == null || page == _currentPage) return;
    _tracker?.onPageChanged(page);
    setState(() => _currentPage = page);
  }

  /// Single tap toggles the controls; double tap zooms.
  bool _onTap(
    BuildContext context,
    PdfViewerController controller,
    PdfViewerGeneralTapHandlerDetails details,
  ) {
    _tracker?.touch();
    switch (details.type) {
      case PdfViewerGeneralTapType.tap:
        _toggleChrome();
        return true;
      case PdfViewerGeneralTapType.doubleTap:
        _toggleZoom(details.documentPosition);
        return true;
      case PdfViewerGeneralTapType.longPress:
        // Only claim the gesture when there is actually a highlight under the finger, otherwise
        // long-press must stay free for pdfrx's own select-word.
        unawaited(_removeHighlightAt(details.documentPosition));
        return false;
      case PdfViewerGeneralTapType.secondaryTap:
        return false;
    }
  }

  /// Settles on whole pages in single-page mode.
  ///
  /// Snapping during the gesture would fight the finger, so it happens once the interaction ends -
  /// and only near fit scale, because a reader who has zoomed in to read a figure is panning within
  /// a page, not trying to turn it.
  void _snapToNearestPage() {
    if (!_controller.isReady) return;
    final page = _controller.pageNumber;
    if (page == null) return;

    final fitWidth = _controller.calcMatrixFitWidthForPage(pageNumber: page);
    if (fitWidth != null && _controller.currentZoom > fitWidth.zoom * 1.05) return;

    _controller.goToPage(pageNumber: page, anchor: PdfPageAnchor.topCenter);
  }

  /// Double tap alternates between fit-width and twice that, centred on what was tapped.
  ///
  /// Zooming to a fixed multiple of *fit width* rather than an absolute scale means the gesture
  /// behaves the same on a phone and on a tablet, and on a paperback-sized page or an A4 one.
  void _toggleZoom(Offset documentPosition) {
    if (!_controller.isReady) return;
    final page = _controller.pageNumber ?? 1;
    final fitWidth = _controller.calcMatrixFitWidthForPage(pageNumber: page);
    if (fitWidth == null) return;

    final fitZoom = fitWidth.zoom;
    if (_controller.currentZoom > fitZoom * 1.05) {
      _controller.goTo(fitWidth);
    } else {
      _controller.goTo(_controller.calcMatrixFor(documentPosition, zoom: fitZoom * 2));
    }
  }

  // --- actions ---------------------------------------------------------------------------------

  void _goToPage(int page) {
    _controller.goToPage(pageNumber: page.clamp(1, _totalPages == 0 ? 1 : _totalPages));
    _showChrome();
  }

  void _fitWidth() {
    final page = _controller.pageNumber ?? 1;
    _controller.goTo(_controller.calcMatrixFitWidthForPage(pageNumber: page));
  }

  void _fitPage() {
    final page = _controller.pageNumber ?? 1;
    _controller.goTo(_controller.calcMatrixForFit(pageNumber: page));
  }

  void _onSelectionChanged(PdfTextSelection selection) {
    final has = selection.hasSelectedText;
    if (has == _hasSelection) return;
    // Selecting text hides the chrome: the toolbar that matters now is the selection one, and two
    // bars fighting over the bottom of the screen helps nobody.
    setState(() {
      _hasSelection = has;
      if (has) {
        _chromeTimer?.cancel();
        _chromeVisible = false;
      }
    });
  }

  /// Turns the live selection into stored highlights.
  ///
  /// A selection that wraps across a page break produces one range per page, and each range is
  /// stored separately - a highlight belongs to exactly one page, because that is the unit the
  /// painter draws and the list screen navigates to.
  Future<void> _commitHighlight(Color colour, HighlightStyle style) async {
    if (!_controller.isReady) return;
    final selection = _controller.textSelectionDelegate;
    if (!selection.hasSelectedText) return;

    final ranges = await selection.getSelectedTextRanges();
    final annotations = ref.read(annotationRepositoryProvider);

    for (final range in ranges) {
      final rects = range
          .enumerateFragmentBoundingRects()
          .map((fragment) => fragment.bounds.toPageRect())
          .toList(growable: false);
      if (rects.isEmpty) continue;

      await annotations.addHighlight(
        documentId: widget.documentId,
        pageNumber: range.pageNumber,
        startIndex: range.start,
        endIndex: range.end,
        selectedText: range.text,
        rects: rects,
        colour: colour.toARGB32(),
        style: style,
      );
    }

    await selection.clearTextSelection();
    if (mounted) setState(() => _hasSelection = false);
  }

  Future<void> _copySelection() async {
    if (!_controller.isReady) return;
    await _controller.textSelectionDelegate.copyTextSelection();
    await _clearSelection();
  }

  Future<void> _clearSelection() async {
    if (_controller.isReady) {
      await _controller.textSelectionDelegate.clearTextSelection();
    }
    if (mounted) setState(() => _hasSelection = false);
  }

  /// Offers to remove a highlight when one is long-pressed.
  Future<void> _removeHighlightAt(Offset documentPosition) async {
    final hit = _controller.getPdfPageHitTestResult(
      documentPosition,
      useDocumentLayoutCoordinates: true,
    );
    if (hit == null) return;

    final onPage = await ref
        .read(annotationRepositoryProvider)
        .highlightsForPage(widget.documentId, hit.page.pageNumber);

    // Hit-tested in PDF points against the stored geometry, rather than against whatever was last
    // painted - the same numbers that survive zoom and rotation.
    final match = onPage.where(
      (highlight) => highlight.rects.any(
        (rect) => rect.contains(hit.offset.x, hit.offset.y),
      ),
    );
    if (match.isEmpty || !mounted) return;

    final highlight = match.first;
    final remove = await confirmRemoveHighlight(context, highlight);
    if (remove) {
      await ref.read(annotationRepositoryProvider).deleteHighlight(highlight.id);
    }
  }

  Future<void> _addNote() async {
    _chromeTimer?.cancel();
    final content = await promptForText(
      context,
      title: 'Note on page $_currentPage',
      label: 'Note',
      confirmLabel: 'Save',
    );
    if (content != null) {
      await ref
          .read(annotationRepositoryProvider)
          .addNote(widget.documentId, _currentPage, content);
    }
    if (mounted) _scheduleHide();
  }

  Future<void> _toggleBookmark() async {
    final added = await ref
        .read(annotationRepositoryProvider)
        .toggleBookmark(widget.documentId, _currentPage);
    if (!mounted) return;
    _showChrome();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(added ? 'Bookmarked page $_currentPage' : 'Bookmark removed'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _promptForPage() async {
    _chromeTimer?.cancel();
    final entered = await promptForText(
      context,
      title: 'Go to page',
      initialValue: '$_currentPage',
      label: 'Page 1 to $_totalPages',
      confirmLabel: 'Go',
      keyboardType: TextInputType.number,
    );
    final page = int.tryParse(entered ?? '');
    if (page != null) _goToPage(page);
    if (mounted) _scheduleHide();
  }

  /// The document's own contents, and the reader's bookmarks, in one place.
  Future<void> _showContents() async {
    _chromeTimer?.cancel();
    await ContentsSheet.show(
      context,
      documentId: widget.documentId,
      outline: _outline,
      currentPage: _currentPage,
      onGoToDest: (dest) => _controller.goToDest(dest),
      onGoToPage: _goToPage,
    );
    if (mounted) _scheduleHide();
  }

  Future<void> _showOverflow(DocumentSetting? settings) async {
    _chromeTimer?.cancel();
    final reading = ref.read(readingStateRepositoryProvider);
    final mode = settings?.pageMode ?? PageMode.continuous;

    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      // The sheet outgrew a short screen once it gained the note and annotation entries.
      // Scrollable, and free to use the full height, rather than overflowing.
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.fit_screen_outlined),
                title: const Text('Fit page'),
                onTap: () {
                  Navigator.of(context).pop();
                  _fitPage();
                },
              ),
              ListTile(
                leading: const Icon(Icons.width_normal_outlined),
                title: const Text('Fit width'),
                onTap: () {
                  Navigator.of(context).pop();
                  _fitWidth();
                },
              ),
              ListTile(
                leading: const Icon(Icons.numbers_outlined),
                title: const Text('Go to page'),
                onTap: () {
                  Navigator.of(context).pop();
                  _promptForPage();
                },
              ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.tune),
                title: const Text('Reading settings'),
                onTap: () {
                  Navigator.of(context).pop();
                  ReaderSettingsSheet.show(context, widget.documentId);
                },
              ),
              ListTile(
                leading: const Icon(Icons.note_add_outlined),
                title: Text('Add a note on page $_currentPage'),
                onTap: () {
                  Navigator.of(context).pop();
                  _addNote();
                },
              ),
              ListTile(
                leading: const Icon(Icons.sticky_note_2_outlined),
                title: const Text('Notes'),
                onTap: () {
                  Navigator.of(context).pop();
                  context.push('/document/${widget.documentId}/notes');
                },
              ),
              ListTile(
                leading: const Icon(Icons.highlight_alt_outlined),
                title: const Text('Highlights'),
                onTap: () {
                  Navigator.of(context).pop();
                  context.push('/document/${widget.documentId}/highlights');
                },
              ),
              const Divider(),
              SwitchListTile(
                secondary: const Icon(Icons.auto_stories_outlined),
                title: const Text('One page at a time'),
                subtitle: const Text('Instead of a continuous scroll'),
                value: mode == PageMode.single,
                onChanged: (single) {
                  Navigator.of(context).pop();
                  reading.setPageMode(
                    widget.documentId,
                    single ? PageMode.single : PageMode.continuous,
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
    if (mounted) _scheduleHide();
  }

  /// Applies the document's brightness preference.
  ///
  /// A null value means "leave the system alone", which is not the same as a brightness of zero -
  /// automatic brightness is doing something useful outdoors and should not be overridden unless
  /// the reader asked.
  void _applyBrightness(double? value) {
    if (value == _appliedBrightness) return;
    _appliedBrightness = value;
    if (value == null) {
      unawaited(ScreenBrightness.instance.resetApplicationScreenBrightness());
    } else {
      unawaited(ScreenBrightness.instance.setApplicationScreenBrightness(value.clamp(0.0, 1.0)));
    }
  }

  /// Applies the document's orientation preference, and only when it actually changes - calling
  /// into SystemChrome on every rebuild would fight the device's own rotation handling.
  void _applyOrientation(OrientationLock lock) {
    if (lock == _appliedOrientation) return;
    _appliedOrientation = lock;
    SystemChrome.setPreferredOrientations(orientationsFor(lock));
  }

  // --- build -----------------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final documentAsync = ref.watch(readerDocumentProvider(widget.documentId));
    final settings = ref.watch(readerSettingsProvider(widget.documentId)).value;
    final bookmark = ref
        .watch(pageBookmarkProvider(
          (documentId: widget.documentId, pageNumber: _currentPage),
        ))
        .value;
    final notes = ref
            .watch(pageNotesProvider(
              (documentId: widget.documentId, pageNumber: _currentPage),
            ))
            .value ??
        const [];

    final highlights = ref.watch(documentHighlightsProvider(widget.documentId)).value
        ?? const <Highlight>[];

    // A document set to auto follows the app default, which is what makes one preference turn the
    // whole library landscape while a single document can still be pinned the other way.
    _applyOrientation(
      resolveOrientation(
        document: settings?.orientation ?? OrientationLock.auto,
        appDefault: ref.watch(defaultOrientationProvider).value ?? OrientationLock.landscape,
      ),
    );
    _applyBrightness(settings?.brightness);

    // The reader carries its own theme, because the page is the subject and the surround should
    // stay out of the way. A document left on "App" follows the app-wide theme.
    final readerTheme = _readerTheme(settings);
    final gutter = AppTheme.readerGutter(readerTheme);

    return Theme(
      data: AppTheme.of(readerTheme),
      child: Scaffold(
        backgroundColor: gutter,
        body: documentAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => _ReaderError(
            message: 'This document could not be loaded.',
            detail: '$error',
            onBack: () => context.pop(),
          ),
          data: (document) {
            if (document == null) {
              return _ReaderError(
                message: 'This document is no longer in your library.',
                onBack: () => context.pop(),
              );
            }
            // The row can outlive the file - a restore from backup, or storage cleared by the
            // system. Better to say so and offer a way out than to hand pdfrx a path that is not
            // there and show its loader forever.
            if (!File(document.filePath).existsSync()) {
              return _ReaderError(
                message: 'The file for "${document.title}" is missing.',
                detail: 'It may have been removed when storage was cleared. Import it again, or '
                    'remove it from your library.',
                onBack: () => context.pop(),
                onRemove: () async {
                  await ref.read(libraryActionsProvider).delete(document);
                  if (context.mounted) context.pop();
                },
              );
            }
            return Stack(
              fit: StackFit.expand,
              children: [
                _buildViewer(document, settings, gutter, highlights),
                // The ambient readout yields to anything deliberate. Relying on the chrome to cover
                // it was not enough: those bars are 94% opaque, so the time ghosted through behind
                // the page slider. The selection toolbar is the other claimant - at a large text
                // scale its bottom edge reaches down into the same corner.
                if (!_chromeVisible && !_hasSelection) const ReadingStatus(),
                ReaderChrome(
                  visible: _chromeVisible,
                  title: document.title,
                  currentPage: _currentPage,
                  totalPages: _totalPages,
                  isBookmarked: bookmark != null,
                  hasNotesOnPage: notes.isNotEmpty,
                  onBack: () => context.pop(),
                  onToggleBookmark: _toggleBookmark,
                  onSearch: () {
                    _chromeTimer?.cancel();
                    setState(() {
                      _searchOpen = true;
                      _chromeVisible = false;
                    });
                  },
                  onContents: _showContents,
                  onOverflow: () => _showOverflow(settings),
                  onPageSelected: _goToPage,
                  onTapIndicator: _promptForPage,
                ),
                if (_hasSelection)
                  SelectionToolbar(
                    onHighlight: _commitHighlight,
                    onCopy: _copySelection,
                    onDismiss: _clearSelection,
                  ),
                if (_searchOpen && _searcher != null)
                  Align(
                    alignment: Alignment.topCenter,
                    child: SearchPanel(
                      searcher: _searcher!,
                      onClose: () {
                        _searcher!.resetTextSearch();
                        setState(() => _searchOpen = false);
                      },
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildViewer(
    Document document,
    DocumentSetting? settings,
    Color gutter,
    List<Highlight> highlights,
  ) {
    final mode = settings?.pageMode ?? PageMode.continuous;
    final readerTheme = _readerTheme(settings);

    // The page is held back until the saved position has been applied. Without this the reader
    // sees page 1 for a frame before being thrown to page 47, which reads as a glitch even though
    // the restore worked perfectly.
    return AnimatedOpacity(
      opacity: _restored ? 1 : 0,
      duration: const Duration(milliseconds: 120),
      child: ReaderTheme.apply(
        mode: readerTheme,
        invertPages: settings?.invertPages ?? true,
        nightStrength:
            ref.watch(nightStrengthProvider).value ?? PreferenceRepository.defaultNightStrength,
        child: _viewer(document, mode, gutter, settings, highlights),
      ),
    );
  }

  Widget _viewer(
    Document document,
    PageMode mode,
    Color gutter,
    DocumentSetting? settings,
    List<Highlight> highlights,
  ) {
    final searcher = _searcher;

    return PdfViewer.file(
      document.filePath,
      controller: _controller,
      passwordProvider: _askForPassword,
      initialPageNumber: widget.initialPage ?? document.currentPage,
      params: PdfViewerParams(
        backgroundColor: gutter,
        margin: 12,
        layoutPages: PageLayouts.forMode(mode),
        // Reading only ever moves up and down. The clamp refuses to zoom out past fit-width, so the
        // page always fills the screen and there is no slack to drift into, and it pins the
        // horizontal position while the content fits. Zoom in and the pin lifts by itself, because
        // then there genuinely is more page to reach.
        normalizeMatrix: (matrix, viewSize, layout, controller) {
          if (controller == null || !controller.isReady) return matrix;
          final clamped = clampToVertical(
            zoom: matrix.zoom,
            position: matrix.calcPosition(viewSize),
            viewSize: viewSize,
            documentSize: layout.documentSize,
          );
          return controller.calcMatrixFor(
            clamped.position,
            zoom: clamped.zoom,
            viewSize: viewSize,
          );
        },
        // The floor is whatever makes the page fit, not a fixed number. A flat 0.9 is still too
        // zoomed in for a landscape page, which leaves it wider than the screen with no way to
        // zoom out far enough to see it. 6x is past the point where a scanned page turns to mush.
        sizeDelegateProvider: PdfViewerSizeDelegateProviderLegacy(
          maxScale: 6,
          // A document opens filling the width. coverZoom is exactly that - the scale at which the
          // document's bounding box spans the viewport - whereas fitZoom fits the whole page, which
          // on a tall page leaves it smaller than the screen with slack either side.
          calculateInitialZoom: (document, controller, fitZoom, coverZoom) => coverZoom,
        ),
        // Caps PDFium's decoded-page cache so a long scanned book cannot exhaust memory.
        maxImageBytesCachedOnMemory: Verengai.maxPageCacheBytes,
        onViewerReady: _onViewerReady,
        onPageChanged: _onPageChanged,
        onGeneralTap: _onTap,
        onInteractionEnd: mode == PageMode.single ? (_) => _snapToNearestPage() : null,
        textSelectionParams: PdfTextSelectionParams(
          // We draw our own toolbar - pdfrx's built-in menu only offers copy, and highlighting is
          // the thing a reader actually reaches for.
          showContextMenuAutomatically: false,
          onTextSelectionChange: _onSelectionChanged,
        ),
        pagePaintCallbacks: [
          buildHighlightPainter(
            byPage: groupByPage(highlights),
            themeMode: _readerTheme(settings),
            invertPages: settings?.invertPages ?? true,
          ),
          if (searcher != null) searcher.pageTextMatchPaintCallback,
        ],
        loadingBannerBuilder: (context, bytes, total) =>
            const Center(child: CircularProgressIndicator()),
        errorBannerBuilder: (context, error, stackTrace, documentRef) => _ReaderError(
          message: 'This file could not be opened.',
          detail: '$error',
          onBack: () => context.pop(),
        ),
      ),
    );
  }

  /// The theme this document reads in: its own choice, or the app-wide one when it has none.
  ReaderThemeMode _readerTheme(DocumentSetting? settings) =>
      settings?.theme ??
      AppTheme.resolve(
        ref.watch(appThemeModeProvider).value ?? AppThemeMode.system,
        systemIsDark: MediaQuery.platformBrightnessOf(context) == Brightness.dark,
      );

  /// Prompts for a password when the PDF is encrypted.
  ///
  /// pdfrx calls this repeatedly until it returns a working password or null, so cancelling has to
  /// return null rather than an empty string, which would loop.
  Future<String?> _askForPassword() async {
    if (!mounted) return null;
    return promptForText(
      context,
      title: 'Password required',
      label: 'Document password',
      confirmLabel: 'Open',
      obscureText: true,
    );
  }
}

/// Shown when a document cannot be opened at all.
class _ReaderError extends StatelessWidget {
  const _ReaderError({
    required this.message,
    this.detail,
    required this.onBack,
    this.onRemove,
  });

  final String message;
  final String? detail;
  final VoidCallback onBack;
  final Future<void> Function()? onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, size: 48, color: theme.colorScheme.error),
            const SizedBox(height: 16),
            Text(message, style: theme.textTheme.titleMedium, textAlign: TextAlign.center),
            if (detail != null) ...[
              const SizedBox(height: 8),
              Text(
                detail!,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            ],
            const SizedBox(height: 24),
            FilledButton(onPressed: onBack, child: const Text('Back to library')),
            if (onRemove != null)
              TextButton(
                onPressed: onRemove,
                style: TextButton.styleFrom(foregroundColor: theme.colorScheme.error),
                child: const Text('Remove from library'),
              ),
          ],
        ),
      ),
    );
  }
}
