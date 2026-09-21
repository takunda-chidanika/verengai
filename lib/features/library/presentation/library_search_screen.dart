import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:verengai/core/utils/debouncer.dart';
import 'package:verengai/core/widgets/empty_state.dart';
import 'package:verengai/domain/models/enums.dart';
import 'package:verengai/domain/models/library_query.dart';
import 'package:verengai/features/library/providers/library_providers.dart';
import 'package:verengai/features/library/widgets/document_actions_sheet.dart';
import 'package:verengai/features/library/widgets/document_list_tile.dart';

/// Search across the whole library, reached from the Home quick action.
///
/// Separate from the library's own search box because it starts focused and spans every shelf and
/// folder, which is what you want when you know the document exists but not where you filed it.
class LibrarySearchScreen extends ConsumerStatefulWidget {
  const LibrarySearchScreen({super.key});

  @override
  ConsumerState<LibrarySearchScreen> createState() => _LibrarySearchScreenState();
}

class _LibrarySearchScreenState extends ConsumerState<LibrarySearchScreen> {
  final _controller = TextEditingController();
  final _debounce = Debouncer(const Duration(milliseconds: 250));
  String _term = '';

  @override
  void dispose() {
    _controller.dispose();
    _debounce.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: _controller,
          autofocus: true,
          decoration: InputDecoration(
            hintText: 'Search your library',
            border: InputBorder.none,
            filled: false,
            suffixIcon: _term.isEmpty
                ? null
                : IconButton(
                    icon: const Icon(Icons.clear),
                    onPressed: () {
                      _controller.clear();
                      _debounce.cancel();
                      setState(() => _term = '');
                    },
                  ),
          ),
          onChanged: (value) =>
              _debounce.run(() => setState(() => _term = value.trim())),
        ),
      ),
      body: _term.isEmpty
          ? const EmptyState(
              icon: Icons.search,
              title: 'Find a document',
              message: 'Search looks at document titles and file names, across every folder.',
            )
          : _results(),
    );
  }

  /// Watched only once there is something to search for, so an empty box costs no query.
  Widget _results() {
    return ref
        .watch(libraryDocumentsProvider(
          LibraryQuery(search: _term, sort: LibrarySort.name),
        ))
        .when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => EmptyState(
                icon: Icons.error_outline,
                title: 'Search failed',
                message: '$error',
              ),
              data: (items) {
                if (items.isEmpty) {
                  return EmptyState(
                    icon: Icons.search_off,
                    title: 'Nothing matched "$_term"',
                  );
                }
                return ListView.separated(
                  itemCount: items.length,
                  separatorBuilder: (context, index) =>
                      const Divider(height: 1, indent: 72),
                  itemBuilder: (context, index) {
                    final document = items[index];
                    return DocumentListTile(
                      document: document,
                      onTap: () => context.push('/reader/${document.id}'),
                      onLongPress: () => DocumentActionsSheet.show(context, document),
                    );
                  },
                );
              },
            );
  }
}
