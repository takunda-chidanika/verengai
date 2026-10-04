import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:verengai/core/utils/date_format.dart';
import 'package:verengai/core/widgets/empty_state.dart';
import 'package:verengai/features/document/providers/document_providers.dart';
import 'package:verengai/features/reader/widgets/outline_tree.dart';

/// Where do I want to be? - answered two ways.
///
/// The document's own table of contents and the reader's bookmarks are the same question, so they
/// share one sheet rather than living in two places, which is also why bookmarks no longer hide in
/// the overflow menu.
class ContentsSheet extends ConsumerStatefulWidget {
  const ContentsSheet({
    super.key,
    required this.documentId,
    required this.outline,
    required this.currentPage,
    required this.onGoToDest,
    required this.onGoToPage,
  });

  final int documentId;

  /// Null while it is still loading; empty when the PDF simply has no outline.
  final List<PdfOutlineNode>? outline;

  final int currentPage;
  final void Function(PdfDest dest) onGoToDest;
  final void Function(int page) onGoToPage;

  static Future<void> show(
    BuildContext context, {
    required int documentId,
    required List<PdfOutlineNode>? outline,
    required int currentPage,
    required void Function(PdfDest dest) onGoToDest,
    required void Function(int page) onGoToPage,
  }) =>
      showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        isScrollControlled: true,
        builder: (context) => ContentsSheet(
          documentId: documentId,
          outline: outline,
          currentPage: currentPage,
          onGoToDest: onGoToDest,
          onGoToPage: onGoToPage,
        ),
      );

  @override
  ConsumerState<ContentsSheet> createState() => _ContentsSheetState();
}

class _ContentsSheetState extends ConsumerState<ContentsSheet> {
  final _expanded = <int>{};

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: SafeArea(
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.7,
          child: Column(
            children: [
              const TabBar(
                tabs: [
                  Tab(text: 'Contents'),
                  Tab(text: 'Bookmarks'),
                ],
              ),
              Expanded(
                child: TabBarView(
                  children: [_contents(context), _bookmarks(context)],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _contents(BuildContext context) {
    final outline = widget.outline;
    if (outline == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (outline.isEmpty) {
      // Scanned papers almost never carry an outline. Saying so beats an empty list that reads as
      // broken, and search is the thing that actually helps here.
      return const EmptyState(
        icon: Icons.toc,
        title: 'This document has no contents',
        message: 'Not every PDF carries one - scanned papers rarely do. Searching the text will '
            'usually find what you are after.',
      );
    }

    final rows = flattenOutline(outline, expanded: _expanded);
    final current = currentOutlineIndex(rows, widget.currentPage);

    return ListView.builder(
      // Opens at the chapter you are in rather than at the title page.
      controller: ScrollController(
        initialScrollOffset: current == null ? 0 : (current * 56.0 - 120).clamp(0, double.infinity),
      ),
      padding: const EdgeInsets.only(bottom: 16),
      itemCount: rows.length,
      itemBuilder: (context, index) => _OutlineTile(
        row: rows[index],
        isCurrent: rows[index].index == current,
        isExpanded: _expanded.contains(rows[index].index),
        onToggle: () => setState(() {
          _expanded.contains(rows[index].index)
              ? _expanded.remove(rows[index].index)
              : _expanded.add(rows[index].index);
        }),
        onTap: () {
          final dest = rows[index].node.dest;
          if (dest == null) return;
          Navigator.of(context).pop();
          widget.onGoToDest(dest);
        },
      ),
    );
  }

  Widget _bookmarks(BuildContext context) {
    final bookmarks =
        ref.watch(documentBookmarksProvider(widget.documentId)).value ?? const [];

    if (bookmarks.isEmpty) {
      return const EmptyState(
        icon: Icons.bookmark_border,
        title: 'No bookmarks yet',
        message: 'Tap the bookmark icon while reading to save a page.',
      );
    }

    final theme = Theme.of(context);
    return ListView.separated(
      itemCount: bookmarks.length,
      separatorBuilder: (context, index) => const Divider(height: 1, indent: 64),
      itemBuilder: (context, index) {
        final bookmark = bookmarks[index];
        return ListTile(
          leading: CircleAvatar(
            backgroundColor: theme.colorScheme.surfaceContainerHigh,
            child: Text('${bookmark.pageNumber}', style: theme.textTheme.labelMedium),
          ),
          title: Text(bookmark.title ?? 'Page ${bookmark.pageNumber}'),
          subtitle: Text(DateFormatting.longDate(bookmark.createdAt)),
          onTap: () {
            Navigator.of(context).pop();
            widget.onGoToPage(bookmark.pageNumber);
          },
        );
      },
    );
  }
}

class _OutlineTile extends StatelessWidget {
  const _OutlineTile({
    required this.row,
    required this.isCurrent,
    required this.isExpanded,
    required this.onToggle,
    required this.onTap,
  });

  final OutlineRow row;
  final bool isCurrent;
  final bool isExpanded;
  final VoidCallback onToggle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasChildren = row.node.children.isNotEmpty;

    return ListTile(
      dense: true,
      selected: isCurrent,
      contentPadding: EdgeInsets.only(left: 16.0 + row.depth * 18, right: 8),
      // A heading with no destination is a label, not a button that does nothing.
      onTap: row.isNavigable ? onTap : (hasChildren ? onToggle : null),
      title: Text(
        row.title,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: theme.textTheme.bodyMedium?.copyWith(
          fontWeight: isCurrent || row.depth == 0 ? FontWeight.w600 : FontWeight.w400,
          color: row.isNavigable
              ? (isCurrent ? theme.colorScheme.primary : null)
              : theme.colorScheme.onSurfaceVariant,
        ),
      ),
      trailing: hasChildren
          ? IconButton(
              icon: Icon(isExpanded ? Icons.expand_less : Icons.expand_more),
              tooltip: isExpanded ? 'Collapse' : 'Expand',
              onPressed: onToggle,
            )
          : (row.pageNumber == null
              ? null
              : Text('${row.pageNumber}', style: theme.textTheme.labelSmall)),
    );
  }
}
