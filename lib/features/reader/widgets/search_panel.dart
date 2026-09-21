import 'package:flutter/material.dart';
import 'package:pdfrx/pdfrx.dart';

/// In-document text search, per BRD section 21.
///
/// Sits over the page rather than replacing it, so a reader can see the match land while the result
/// list is still open. Results stream in as pdfrx works through the document, which is why the
/// count carries a progress bar rather than waiting for a total.
class SearchPanel extends StatefulWidget {
  const SearchPanel({
    super.key,
    required this.searcher,
    required this.onClose,
  });

  final PdfTextSearcher searcher;
  final VoidCallback onClose;

  @override
  State<SearchPanel> createState() => _SearchPanelState();
}

class _SearchPanelState extends State<SearchPanel> {
  final _controller = TextEditingController();
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    widget.searcher.addListener(_onSearcherChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) => _focus.requestFocus());
  }

  @override
  void dispose() {
    widget.searcher.removeListener(_onSearcherChanged);
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _onSearcherChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final searcher = widget.searcher;
    final matches = searcher.matches;
    final current = searcher.currentIndex;

    return Material(
      color: theme.colorScheme.surface,
      elevation: 3,
      child: SafeArea(
        bottom: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.arrow_back),
                  tooltip: 'Close search',
                  onPressed: widget.onClose,
                ),
                Expanded(
                  child: TextField(
                    controller: _controller,
                    focusNode: _focus,
                    textInputAction: TextInputAction.search,
                    decoration: const InputDecoration(
                      hintText: 'Search this document',
                      border: InputBorder.none,
                      filled: false,
                    ),
                    onChanged: (term) => term.trim().isEmpty
                        ? searcher.resetTextSearch()
                        : searcher.startTextSearch(term.trim(), caseInsensitive: true),
                  ),
                ),
                if (searcher.isSearching)
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 12),
                    child: SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                else
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Text(
                      matches.isEmpty
                          ? '0'
                          : '${(current ?? 0) + 1} / ${matches.length}',
                      style: theme.textTheme.labelMedium,
                    ),
                  ),
                IconButton(
                  icon: const Icon(Icons.keyboard_arrow_up),
                  tooltip: 'Previous match',
                  onPressed: matches.isEmpty ? null : searcher.goToPrevMatch,
                ),
                IconButton(
                  icon: const Icon(Icons.keyboard_arrow_down),
                  tooltip: 'Next match',
                  onPressed: matches.isEmpty ? null : searcher.goToNextMatch,
                ),
              ],
            ),
            if (_controller.text.trim().isNotEmpty)
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.sizeOf(context).height * 0.38,
                ),
                child: matches.isEmpty && !searcher.isSearching
                    ? Padding(
                        padding: const EdgeInsets.all(20),
                        child: Text(
                          'No matches. Scanned documents without a text layer cannot be '
                          'searched.',
                          style: theme.textTheme.bodySmall
                              ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                        ),
                      )
                    : ListView.separated(
                        shrinkWrap: true,
                        itemCount: matches.length,
                        separatorBuilder: (context, index) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final match = matches[index];
                          return ListTile(
                            dense: true,
                            selected: index == current,
                            leading: Text(
                              'p${match.pageNumber}',
                              style: theme.textTheme.labelMedium
                                  ?.copyWith(color: theme.colorScheme.primary),
                            ),
                            title: Text(
                              _snippet(match),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall,
                            ),
                            onTap: () => searcher.goToMatchOfIndex(index),
                          );
                        },
                      ),
              ),
          ],
        ),
      ),
    );
  }

  /// A little of the surrounding sentence, so a result list is scannable rather than a column of
  /// identical search terms.
  static String _snippet(PdfPageTextRange match) {
    const padding = 40;
    final full = match.pageText.fullText;
    final start = (match.start - padding).clamp(0, full.length);
    final end = (match.end + padding).clamp(0, full.length);
    final text = full.substring(start, end).replaceAll(RegExp(r'\s+'), ' ').trim();
    return '${start > 0 ? '…' : ''}$text${end < full.length ? '…' : ''}';
  }
}
