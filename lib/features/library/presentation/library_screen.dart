import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:verengai/core/utils/debouncer.dart';
import 'package:verengai/core/widgets/confirm_dialog.dart';
import 'package:verengai/core/widgets/empty_state.dart';
import 'package:verengai/data/db/app_database.dart';
import 'package:verengai/data/providers.dart';
import 'package:verengai/domain/models/enums.dart';
import 'package:verengai/domain/models/library_query.dart';
import 'package:verengai/domain/services/import_pdf_service.dart';
import 'package:verengai/features/import/providers/import_controller.dart';
import 'package:verengai/features/settings/providers/settings_providers.dart';
import 'package:verengai/features/library/providers/folder_providers.dart';
import 'package:verengai/features/library/providers/library_providers.dart';
import 'package:verengai/features/library/widgets/document_actions_sheet.dart';
import 'package:verengai/features/library/widgets/storage_gate.dart';
import 'package:verengai/features/library/widgets/document_grid_tile.dart';
import 'package:verengai/features/library/widgets/document_list_tile.dart';

/// The library: every imported document, sorted onto shelves, with folders at the root.
class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key});

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> {
  final _searchController = TextEditingController();
  // Typing should not re-query on every keystroke; a short pause is enough to feel instant.
  final _searchDebounce = Debouncer(const Duration(milliseconds: 250));
  bool _searching = false;

  @override
  void dispose() {
    _searchController.dispose();
    _searchDebounce.dispose();
    super.dispose();
  }

  void _stopSearching() {
    _searchDebounce.cancel();
    _searchController.clear();
    ref.read(libraryQueryProvider.notifier).clearSearch();
    setState(() => _searching = false);
  }

  @override
  Widget build(BuildContext context) {
    final query = ref.watch(libraryQueryProvider);
    final documents = ref.watch(libraryDocumentsProvider(query));
    final importing = ref.watch(importControllerProvider);
    final view = ref.watch(libraryViewPreferenceProvider).value ?? LibraryView.list;
    // Folders only belong at the top of an unfiltered, unsearched library - mixing them into a
    // "Completed" shelf or a set of search results would make no sense.
    final showFolders =
        query.filter == LibraryFilter.all && query.search.isEmpty;
    final folders = showFolders
        ? ref.watch(childFoldersProvider(null)).value ?? const <Folder>[]
        : const <Folder>[];

    return Scaffold(
      appBar: AppBar(
        leading: _searching ? BackButton(onPressed: _stopSearching) : null,
        title: _searching
            ? TextField(
                controller: _searchController,
                autofocus: true,
                decoration: const InputDecoration(
                  hintText: 'Search your library',
                  border: InputBorder.none,
                  filled: false,
                ),
                onChanged: (term) => _searchDebounce.run(
                  () => ref.read(libraryQueryProvider.notifier).setSearch(term),
                ),
              )
            : const Text('Library'),
        bottom: _searching
            ? null
            : PreferredSize(
                preferredSize: const Size.fromHeight(52),
                child: SizedBox(
                  height: 52,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    children: [
                      for (final filter in LibraryFilter.values)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: FilterChip(
                            label: Text(filter.label),
                            selected: query.filter == filter,
                            onSelected: (_) =>
                                ref.read(libraryQueryProvider.notifier).setFilter(filter),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
        actions: _searching
            ? null
            : [
                IconButton(
                  icon: const Icon(Icons.search),
                  tooltip: 'Search',
                  onPressed: () => setState(() => _searching = true),
                ),
                IconButton(
                  icon: Icon(view == LibraryView.list ? Icons.grid_view : Icons.view_list),
                  tooltip: view == LibraryView.list ? 'Grid view' : 'List view',
                  onPressed: () => ref.read(preferenceRepositoryProvider).setLibraryView(
                        view == LibraryView.list ? LibraryView.grid : LibraryView.list,
                      ),
                ),
                PopupMenuButton<String>(
                  icon: const Icon(Icons.more_vert),
                  onSelected: (choice) async {
                    if (choice == 'folder') {
                      final name = await promptForText(
                        context,
                        title: 'New folder',
                        label: 'Folder name',
                        confirmLabel: 'Create',
                      );
                      if (name != null) {
                        await ref.read(folderRepositoryProvider).create(
                          name,
                          storage: ref.read(libraryStorageProvider),
                        );
                      }
                      return;
                    }
                    final sort = LibrarySort.values.firstWhere((s) => s.name == choice);
                    ref.read(libraryQueryProvider.notifier).setSort(sort);
                  },
                  itemBuilder: (context) => [
                    const PopupMenuItem(value: 'folder', child: Text('New folder')),
                    const PopupMenuDivider(),
                    for (final sort in LibrarySort.values)
                      CheckedPopupMenuItem(
                        value: sort.name,
                        checked: query.sort == sort,
                        child: Text(sort.label),
                      ),
                  ],
                ),
              ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: importing ? null : _import,
        icon: importing
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.add),
        label: Text(importing ? 'Importing' : 'Import PDF'),
      ),
      body: StorageGate(
        child: documents.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => EmptyState(
          icon: Icons.error_outline,
          title: 'The library could not be read',
          message: '$error',
        ),
        data: (items) {
          if (items.isEmpty && folders.isEmpty) return _empty(query);
          return view == LibraryView.grid
              ? _grid(items, folders)
              : _list(items, folders);
          },
        ),
      ),
    );
  }

  Widget _empty(LibraryQuery query) {
    if (query.search.isNotEmpty) {
      return EmptyState(
        icon: Icons.search_off,
        title: 'Nothing matched "${query.search}"',
        message: 'Search looks at document titles and file names.',
      );
    }
    return EmptyState(
      showLogo: query.filter == LibraryFilter.all,
      icon: Icons.filter_list_off,
      title: switch (query.filter) {
        LibraryFilter.all => 'Your library is empty',
        LibraryFilter.reading => 'Nothing on the go',
        LibraryFilter.unread => 'Nothing unread',
        LibraryFilter.completed => 'Nothing finished yet',
        LibraryFilter.favourites => 'No favourites yet',
      },
      message: query.filter == LibraryFilter.all
          ? 'Import a PDF to get started. It stays on this device.'
          : null,
    );
  }

  Widget _list(List<Document> items, List<Folder> folders) => ListView(
        // Clears the floating action button so the last row is never stuck beneath it.
        padding: const EdgeInsets.only(bottom: 96),
        children: [
          for (final folder in folders)
            _FolderRow(
              folder: folder,
              onTap: () => context.push('/library/folder/${folder.id}'),
            ),
          if (folders.isNotEmpty && items.isNotEmpty) const Divider(height: 1),
          for (final document in items)
            DocumentListTile(
              document: document,
              onTap: () => context.push('/reader/${document.id}'),
              onLongPress: () => DocumentActionsSheet.show(context, document),
            ),
        ],
      );

  Widget _grid(List<Document> items, List<Folder> folders) => CustomScrollView(
        slivers: [
          if (folders.isNotEmpty)
            SliverList.list(
              children: [
                for (final folder in folders)
                  _FolderRow(
                    folder: folder,
                    onTap: () => context.push('/library/folder/${folder.id}'),
                  ),
                const Divider(height: 1),
              ],
            ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 96),
            sliver: SliverGrid.builder(
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 180,
                childAspectRatio: 0.62,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
              ),
              itemCount: items.length,
              itemBuilder: (context, index) => DocumentGridTile(
                document: items[index],
                onTap: () => context.push('/reader/${items[index].id}'),
                onLongPress: () => DocumentActionsSheet.show(context, items[index]),
              ),
            ),
          ),
        ],
      );

  Future<void> _import() async {
    final results = await ref.read(importControllerProvider.notifier).pickAndImport();
    if (!mounted || results.isEmpty) return;

    final added = results.whereType<ImportAdded>().toList();
    final duplicates = results.whereType<ImportDuplicate>().toList();
    final failures = results.whereType<ImportFailed>().toList();

    final (text, openId) = switch ((added.length, duplicates.length, failures.length)) {
      (1, 0, 0) => ('Added "${added.first.title}"', added.first.documentId),
      (0, 1, 0) => (
          '"${duplicates.first.title}" is already in your library',
          duplicates.first.documentId,
        ),
      (0, 0, 1) => (failures.first.reason, null),
      _ => (
          [
            if (added.isNotEmpty) '${added.length} added',
            if (duplicates.isNotEmpty) '${duplicates.length} already there',
            if (failures.isNotEmpty) '${failures.length} could not be read',
          ].join(', '),
          added.isNotEmpty ? added.first.documentId : null,
        ),
    };

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
        action: openId == null
            ? null
            : SnackBarAction(
                label: 'Open',
                onPressed: () => context.push('/reader/$openId'),
              ),
      ),
    );
  }
}

class _FolderRow extends ConsumerWidget {
  const _FolderRow({required this.folder, required this.onTap});

  final Folder folder;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(folderDocumentCountProvider(folder.id)).value ?? 0;
    return ListTile(
      leading: const Icon(Icons.folder_outlined, size: 32),
      title: Text(folder.name),
      subtitle: Text(count == 1 ? '1 document' : '$count documents'),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }
}
