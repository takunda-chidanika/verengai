import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/empty_state.dart';
import '../../../domain/models/enums.dart';
import '../../../domain/services/import_pdf_service.dart';
import '../../import/providers/import_controller.dart';
import '../providers/library_providers.dart';
import '../widgets/document_list_tile.dart';

/// The library: every imported document, filtered onto shelves.
class LibraryScreen extends ConsumerWidget {
  const LibraryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final query = ref.watch(libraryQueryProvider);
    final documents = ref.watch(libraryDocumentsProvider(query));
    final importing = ref.watch(importControllerProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Library'),
        bottom: PreferredSize(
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
        actions: [
          PopupMenuButton<LibrarySort>(
            icon: const Icon(Icons.sort),
            tooltip: 'Sort',
            initialValue: query.sort,
            onSelected: (sort) => ref.read(libraryQueryProvider.notifier).setSort(sort),
            itemBuilder: (context) => [
              for (final sort in LibrarySort.values)
                PopupMenuItem(value: sort, child: Text(sort.label)),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: importing ? null : () => _import(context, ref),
        icon: importing
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.add),
        label: Text(importing ? 'Importing' : 'Import PDF'),
      ),
      body: documents.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => EmptyState(
          icon: Icons.error_outline,
          title: 'The library could not be read',
          message: '$error',
        ),
        data: (items) {
          if (items.isEmpty) {
            return EmptyState(
              showLogo: query.filter == LibraryFilter.all && query.search.isEmpty,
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
          return ListView.separated(
            // Clears the floating action button so the last row is never stuck under it.
            padding: const EdgeInsets.only(bottom: 96),
            itemCount: items.length,
            separatorBuilder: (context, index) => const Divider(height: 1, indent: 72),
            itemBuilder: (context, index) {
              final document = items[index];
              return DocumentListTile(
                document: document,
                onTap: () => context.push('/reader/${document.id}'),
                onLongPress: () => context.push('/document/${document.id}'),
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _import(BuildContext context, WidgetRef ref) async {
    final results = await ref.read(importControllerProvider.notifier).pickAndImport();
    if (!context.mounted || results.isEmpty) return;

    final messenger = ScaffoldMessenger.of(context);
    final added = results.whereType<ImportAdded>().toList();
    final duplicates = results.whereType<ImportDuplicate>().toList();
    final failures = results.whereType<ImportFailed>().toList();

    final (text, openId) = switch ((added.length, duplicates.length, failures.length)) {
      (1, 0, 0) => ('Added "${added.first.title}"', added.first.documentId),
      (0, 1, 0) => ('"${duplicates.first.title}" is already in your library', duplicates.first.documentId),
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

    messenger.showSnackBar(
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
