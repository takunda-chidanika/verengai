import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:verengai/data/db/app_database.dart';
import 'package:verengai/features/library/providers/folder_providers.dart';

/// Picks a destination folder.
///
/// The whole tree is shown flattened with indentation rather than as expandable nodes: a user's
/// library is a handful of folders a few levels deep, and making them expand branches to find one
/// would be ceremony for nothing.
class MoveToFolderSheet extends ConsumerWidget {
  const MoveToFolderSheet({super.key, this.excludeSubtreeOf, required this.onSelected});

  /// Hides a folder and everything under it - used when moving a folder, which must not be dropped
  /// into its own descendant.
  final int? excludeSubtreeOf;

  /// Called with the chosen folder, or null for the Inbox.
  final void Function(int? folderId) onSelected;

  static Future<void> show(
    BuildContext context, {
    int? excludeSubtreeOf,
    required void Function(int? folderId) onSelected,
  }) =>
      showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        isScrollControlled: true,
        builder: (context) => MoveToFolderSheet(
          excludeSubtreeOf: excludeSubtreeOf,
          onSelected: onSelected,
        ),
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final folders = ref.watch(allFoldersProvider).value ?? const <Folder>[];
    final rows = _flatten(folders, excludeSubtreeOf);

    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            title: Text('Move to', style: Theme.of(context).textTheme.titleMedium),
          ),
          ListTile(
            leading: const Icon(Icons.inbox_outlined),
            title: const Text('Inbox'),
            subtitle: const Text('For documents you have not filed'),
            onTap: () {
              Navigator.of(context).pop();
              onSelected(null);
            },
          ),
          const Divider(height: 1),
          Flexible(
            child: rows.isEmpty
                ? const Padding(
                    padding: EdgeInsets.all(24),
                    child: Text('You have no folders yet.'),
                  )
                : ListView.builder(
                    shrinkWrap: true,
                    itemCount: rows.length,
                    itemBuilder: (context, index) {
                      final (folder, depth) = rows[index];
                      return ListTile(
                        contentPadding: EdgeInsets.only(left: 16.0 + depth * 20, right: 16),
                        leading: const Icon(Icons.folder_outlined),
                        title: Text(folder.name),
                        onTap: () {
                          Navigator.of(context).pop();
                          onSelected(folder.id);
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  /// Walks the tree depth first, returning each folder with its depth.
  static List<(Folder, int)> _flatten(List<Folder> folders, int? excluded) {
    final byParent = <int?, List<Folder>>{};
    for (final folder in folders) {
      byParent.putIfAbsent(folder.parentId, () => []).add(folder);
    }
    for (final siblings in byParent.values) {
      siblings.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    }

    final rows = <(Folder, int)>[];
    void visit(int? parentId, int depth) {
      for (final folder in byParent[parentId] ?? const <Folder>[]) {
        // Skipping the excluded folder also skips its children, since they are only reached
        // through it.
        if (folder.id == excluded) continue;
        rows.add((folder, depth));
        visit(folder.id, depth + 1);
      }
    }

    visit(null, 0);
    return rows;
  }
}
