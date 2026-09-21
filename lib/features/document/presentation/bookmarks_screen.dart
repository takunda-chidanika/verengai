import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:verengai/core/utils/date_format.dart';
import 'package:verengai/core/widgets/confirm_dialog.dart';
import 'package:verengai/core/widgets/empty_state.dart';
import 'package:verengai/data/providers.dart';
import 'package:verengai/features/document/providers/document_providers.dart';

/// Every bookmarked page in one document, per BRD section 18.
class BookmarksScreen extends ConsumerWidget {
  const BookmarksScreen({super.key, required this.documentId});

  final int documentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bookmarks = ref.watch(documentBookmarksProvider(documentId)).value ?? const [];
    final annotations = ref.read(annotationRepositoryProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Bookmarks')),
      body: bookmarks.isEmpty
          ? const EmptyState(
              icon: Icons.bookmark_border,
              title: 'No bookmarks yet',
              message: 'Tap the bookmark icon while reading to save a page.',
            )
          : ListView.separated(
              itemCount: bookmarks.length,
              separatorBuilder: (context, index) => const Divider(height: 1, indent: 64),
              itemBuilder: (context, index) {
                final bookmark = bookmarks[index];
                return Dismissible(
                  key: ValueKey(bookmark.id),
                  direction: DismissDirection.endToStart,
                  background: ColoredBox(
                    color: theme.colorScheme.errorContainer,
                    child: const Align(
                      alignment: Alignment.centerRight,
                      child: Padding(
                        padding: EdgeInsets.only(right: 20),
                        child: Icon(Icons.delete_outline),
                      ),
                    ),
                  ),
                  onDismissed: (_) => annotations.deleteBookmark(bookmark.id),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: theme.colorScheme.surfaceContainerHigh,
                      child: Text(
                        '${bookmark.pageNumber}',
                        style: theme.textTheme.labelMedium,
                      ),
                    ),
                    title: Text(bookmark.title ?? 'Page ${bookmark.pageNumber}'),
                    subtitle: Text(DateFormatting.longDate(bookmark.createdAt)),
                    trailing: IconButton(
                      icon: const Icon(Icons.edit_outlined),
                      tooltip: 'Rename',
                      onPressed: () async {
                        final title = await promptForText(
                          context,
                          title: 'Name this bookmark',
                          initialValue: bookmark.title,
                          label: 'Label',
                        );
                        if (title != null) {
                          await annotations.renameBookmark(bookmark.id, title);
                        }
                      },
                    ),
                    onTap: () => context.push(
                      '/reader/$documentId?page=${bookmark.pageNumber}',
                    ),
                  ),
                );
              },
            ),
    );
  }
}
