import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:verengai/core/widgets/confirm_dialog.dart';
import 'package:verengai/core/widgets/empty_state.dart';
import 'package:verengai/data/db/app_database.dart';
import 'package:verengai/data/providers.dart';
import 'package:verengai/domain/models/library_query.dart';
import 'package:verengai/features/library/providers/folder_providers.dart';
import 'package:verengai/features/library/providers/library_providers.dart';
import 'package:verengai/features/library/widgets/document_actions_sheet.dart';
import 'package:verengai/features/library/widgets/document_list_tile.dart';
import 'package:verengai/features/library/widgets/move_to_folder_sheet.dart';

/// One folder: the folders inside it, then the documents.
class FolderScreen extends ConsumerWidget {
  const FolderScreen({super.key, required this.folderId});

  final int folderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final folder = ref.watch(folderProvider(folderId)).value;
    final children = ref.watch(childFoldersProvider(folderId)).value ?? const <Folder>[];
    final path = ref.watch(folderPathProvider(folderId)).value ?? const <Folder>[];
    final documents = ref
            .watch(libraryDocumentsProvider(
              LibraryQuery(folderId: folderId, scopedToFolder: true),
            ))
            .value ??
        const [];

    final folders = ref.read(folderRepositoryProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(folder?.name ?? 'Folder'),
        actions: [
          PopupMenuButton<String>(
            onSelected: (choice) async {
              switch (choice) {
                case 'new':
                  final name = await promptForText(
                    context,
                    title: 'New folder',
                    label: 'Folder name',
                    confirmLabel: 'Create',
                  );
                  if (name != null) await folders.create(name, parentId: folderId);
                case 'rename':
                  final name = await promptForText(
                    context,
                    title: 'Rename folder',
                    initialValue: folder?.name,
                    label: 'Folder name',
                  );
                  if (name != null) await folders.rename(folderId, name);
                case 'move':
                  if (!context.mounted) return;
                  MoveToFolderSheet.show(
                    context,
                    // A folder cannot be moved into its own descendant without detaching the
                    // branch from the root, so the whole subtree is hidden from the picker.
                    excludeSubtreeOf: folderId,
                    onSelected: (parentId) => folders.move(folderId, parentId),
                  );
                case 'delete':
                  if (!context.mounted) return;
                  final confirmed = await confirm(
                    context,
                    title: 'Delete this folder?',
                    message: 'Folders inside it go too. The documents are kept and moved back '
                        'to the library root.',
                    confirmLabel: 'Delete',
                    destructive: true,
                  );
                  if (confirmed) {
                    await folders.delete(folderId);
                    if (context.mounted) context.pop();
                  }
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem(value: 'new', child: Text('New folder here')),
              PopupMenuItem(value: 'rename', child: Text('Rename folder')),
              PopupMenuItem(value: 'move', child: Text('Move folder')),
              PopupMenuItem(value: 'delete', child: Text('Delete folder')),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          // Only worth the row once there is somewhere above this folder to go back to.
          if (path.length > 1) _Breadcrumbs(path: path, current: folderId),
          Expanded(
            child: children.isEmpty && documents.isEmpty
                ? const EmptyState(
                    icon: Icons.folder_open_outlined,
                    title: 'This folder is empty',
                    message: 'Move documents here from the library, or create a folder inside it.',
                  )
                : ListView(
                    children: [
                      for (final child in children)
                        _FolderTile(
                          folder: child,
                          onTap: () => context.push('/library/folder/${child.id}'),
                        ),
                      if (children.isNotEmpty && documents.isNotEmpty)
                        const Divider(height: 1),
                      for (final document in documents)
                        DocumentListTile(
                          document: document,
                          onTap: () => context.push('/reader/${document.id}'),
                          onLongPress: () => DocumentActionsSheet.show(context, document),
                        ),
                    ],
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.small(
        tooltip: 'New folder',
        onPressed: () async {
          final name = await promptForText(
            context,
            title: 'New folder',
            label: 'Folder name',
            confirmLabel: 'Create',
          );
          if (name != null) await folders.create(name, parentId: folderId);
        },
        child: const Icon(Icons.create_new_folder_outlined),
      ),
    );
  }
}

class _Breadcrumbs extends StatelessWidget {
  const _Breadcrumbs({required this.path, required this.current});

  final List<Folder> path;
  final int current;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      height: 40,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        children: [
          TextButton(
            onPressed: () => context.go('/library'),
            child: const Text('Library'),
          ),
          for (final folder in path) ...[
            Icon(Icons.chevron_right, size: 18, color: theme.colorScheme.onSurfaceVariant),
            TextButton(
              onPressed: folder.id == current
                  ? null
                  : () => context.push('/library/folder/${folder.id}'),
              child: Text(folder.name),
            ),
          ],
        ],
      ),
    );
  }
}

class _FolderTile extends ConsumerWidget {
  const _FolderTile({required this.folder, required this.onTap});

  final Folder folder;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(folderDocumentCountProvider(folder.id)).value ?? 0;
    return ListTile(
      leading: const Icon(Icons.folder_outlined, size: 32),
      title: Text(folder.name),
      subtitle: Text(count == 1 ? '1 document' : '$count documents'),
      onTap: onTap,
    );
  }
}
