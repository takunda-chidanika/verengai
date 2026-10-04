import 'package:flutter/material.dart';

import 'package:verengai/features/reader/widgets/page_indicator.dart';

/// The reader's controls, overlaid on the page and hidden by default.
///
/// BRD section 14 wants the page to dominate and the interface to get out of the way, so this slides
/// away rather than taking permanent space, and a tap anywhere brings it back. Hidden chrome is also
/// kept in the tree with [IgnorePointer] rather than removed, so showing it again is an animation
/// rather than a rebuild.
class ReaderChrome extends StatelessWidget {
  const ReaderChrome({
    super.key,
    required this.visible,
    required this.title,
    required this.currentPage,
    required this.totalPages,
    required this.isBookmarked,
    required this.onBack,
    required this.onToggleBookmark,
    required this.onSearch,
    required this.onContents,
    required this.onOverflow,
    required this.onPageSelected,
    this.hasNotesOnPage = false,
    this.onTapIndicator,
  });

  final bool visible;
  final String title;
  final int currentPage;
  final int totalPages;
  final bool isBookmarked;
  final bool hasNotesOnPage;

  final VoidCallback onBack;
  final VoidCallback onToggleBookmark;
  final VoidCallback onSearch;
  final VoidCallback onContents;
  final VoidCallback onOverflow;
  final ValueChanged<int> onPageSelected;
  final VoidCallback? onTapIndicator;

  static const _animation = Duration(milliseconds: 180);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final surface = theme.colorScheme.surface.withValues(alpha: 0.94);

    return IgnorePointer(
      ignoring: !visible,
      child: AnimatedOpacity(
        opacity: visible ? 1 : 0,
        duration: _animation,
        child: Column(
          children: [
            AnimatedSlide(
              offset: visible ? Offset.zero : const Offset(0, -1),
              duration: _animation,
              curve: Curves.easeOut,
              child: Material(
                color: surface,
                child: SafeArea(
                  bottom: false,
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back),
                        tooltip: 'Back',
                        onPressed: onBack,
                      ),
                      Expanded(
                        child: Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall,
                        ),
                      ),
                      IconButton(
                        icon: Icon(
                          isBookmarked ? Icons.bookmark : Icons.bookmark_border,
                        ),
                        tooltip: isBookmarked ? 'Remove bookmark' : 'Bookmark this page',
                        color: isBookmarked ? theme.colorScheme.primary : null,
                        onPressed: onToggleBookmark,
                      ),
                      IconButton(
                        icon: const Icon(Icons.search),
                        tooltip: 'Search this document',
                        onPressed: onSearch,
                      ),
                      IconButton(
                        icon: const Icon(Icons.toc),
                        tooltip: 'Contents and bookmarks',
                        onPressed: onContents,
                      ),
                      IconButton(
                        icon: const Icon(Icons.more_vert),
                        tooltip: 'More',
                        onPressed: onOverflow,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const Spacer(),
            AnimatedSlide(
              offset: visible ? Offset.zero : const Offset(0, 1),
              duration: _animation,
              curve: Curves.easeOut,
              child: Material(
                color: surface,
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (totalPages > 1)
                          _PageSlider(
                            currentPage: currentPage,
                            totalPages: totalPages,
                            onChanged: onPageSelected,
                          ),
                        PageIndicator(
                          currentPage: currentPage,
                          totalPages: totalPages,
                          hasNotes: hasNotesOnPage,
                          onTap: onTapIndicator,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Scrubs through the document.
///
/// Holds its own value while being dragged so the thumb tracks the finger smoothly; the page only
/// changes when the drag ends, because rendering every page under a fast scrub would stutter.
class _PageSlider extends StatefulWidget {
  const _PageSlider({
    required this.currentPage,
    required this.totalPages,
    required this.onChanged,
  });

  final int currentPage;
  final int totalPages;
  final ValueChanged<int> onChanged;

  @override
  State<_PageSlider> createState() => _PageSliderState();
}

class _PageSliderState extends State<_PageSlider> {
  double? _dragValue;

  @override
  Widget build(BuildContext context) {
    final value = _dragValue ?? widget.currentPage.toDouble();
    final max = widget.totalPages.toDouble();

    return Row(
      children: [
        Expanded(
          child: Slider(
            value: value.clamp(1, max),
            min: 1,
            max: max,
            divisions: widget.totalPages > 1 ? widget.totalPages - 1 : null,
            label: '${value.round()}',
            onChanged: (next) => setState(() => _dragValue = next),
            onChangeEnd: (next) {
              setState(() => _dragValue = null);
              widget.onChanged(next.round());
            },
          ),
        ),
      ],
    );
  }
}
