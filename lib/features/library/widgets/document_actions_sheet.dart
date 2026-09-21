import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:verengai/core/widgets/confirm_dialog.dart';
import 'package:verengai/data/db/app_database.dart';
import 'package:verengai/data/providers.dart';
import 'package:verengai/domain/models/document_x.dart';
import 'package:verengai/domain/models/enums.dart';
import 'package:verengai/features/library/providers/folder_providers.dart';
import 'package:verengai/features/library/widgets/move_to_folder_sheet.dart';

/// Everything you can do to a document, from BRD section 25.
class DocumentActionsSheet extends ConsumerWidget {
  const DocumentActionsSheet({super.key, required this.document});

  final Document document;

  static Future<void> show(BuildContext context, Document document) =>
      showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        isScrollControlled: true,
        builder: (context) => DocumentActionsSheet(document: document),
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final documents = ref.read(documentRepositoryProvider);
    final actions = ref.read(libraryActionsProvider);
    final finished = document.status == DocumentStatus.completed;

    return SafeArea(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text(document.title, style: theme.textTheme.titleMedium),
              subtitle: Text(
                document.status == DocumentStatus.unread
                    ? 'Not started'
                    : '${document.pageSentence}  ·  ${document.progressPercent}%',
              ),
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.menu_book_outlined),
              title: Text(document.isStarted ? 'Continue reading' : 'Open'),
              onTap: () {
                Navigator.of(context).pop();
                context.push('/reader/${document.id}');
              },
            ),
            ListTile(
              leading: Icon(document.isFavourite ? Icons.star : Icons.star_border),
              title: Text(document.isFavourite ? 'Remove from favourites' : 'Add to favourites'),
              onTap: () {
                Navigator.of(context).pop();
                documents.setFavourite(document.id, !document.isFavourite);
              },
            ),
            ListTile(
              leading: Icon(finished ? Icons.restart_alt : Icons.check_circle_outline),
              title: Text(finished ? 'Mark as unread' : 'Mark as completed'),
              subtitle: finished ? const Text('Also returns it to page 1') : null,
              onTap: () {
                Navigator.of(context).pop();
                if (finished) {
                  documents.markUnread(document.id);
                } else {
                  documents.markCompleted(document.id);
                }
              },
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.drive_file_rename_outline),
              title: const Text('Rename'),
              onTap: () async {
                Navigator.of(context).pop();
                final name = await promptForText(
                  context,
                  title: 'Rename document',
                  initialValue: document.title,
                  label: 'Title',
                );
                // Renaming changes the title shown in the library; the file on disk is untouched,
                // so sharing it still sends the name it arrived with.
                if (name != null) await documents.rename(document.id, name);
              },
            ),
            ListTile(
              leading: const Icon(Icons.drive_file_move_outline),
              title: const Text('Move to folder'),
              onTap: () {
                Navigator.of(context).pop();
                MoveToFolderSheet.show(
                  context,
                  onSelected: (folderId) async {
                    // "Library root" now means the Inbox: a document always lives in a directory.
                    final destination =
                        folderId ?? await ref.read(folderRepositoryProvider).inboxId();
                    await documents.moveToFolder(document.id, destination);
                  },
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.info_outline),
              title: const Text('View details'),
              onTap: () {
                Navigator.of(context).pop();
                context.push('/document/${document.id}');
              },
            ),
            ListTile(
              leading: const Icon(Icons.ios_share),
              title: const Text('Share'),
              onTap: () {
                Navigator.of(context).pop();
                actions.share(document);
              },
            ),
            const Divider(height: 1),
            ListTile(
              leading: Icon(Icons.delete_outline, color: theme.colorScheme.error),
              title: Text('Delete', style: TextStyle(color: theme.colorScheme.error)),
              onTap: () async {
                Navigator.of(context).pop();
                final confirmed = await confirm(
                  context,
                  title: 'Delete this document?',
                  message: 'Verengai will remove "${document.title}" and the file it copied, '
                      'along with its bookmarks, notes and highlights. This cannot be undone.',
                  confirmLabel: 'Delete',
                  destructive: true,
                );
                if (confirmed) await actions.delete(document);
              },
            ),
          ],
        ),
      ),
    );
  }
}
