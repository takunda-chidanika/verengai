import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:verengai/core/utils/date_format.dart';
import 'package:verengai/core/widgets/confirm_dialog.dart';
import 'package:verengai/core/widgets/empty_state.dart';
import 'package:verengai/data/db/app_database.dart';
import 'package:verengai/data/providers.dart';
import 'package:verengai/features/document/providers/document_providers.dart';

/// Notes attached to pages, per BRD section 19.
class NotesScreen extends ConsumerWidget {
  const NotesScreen({super.key, required this.documentId});

  final int documentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notes = ref.watch(documentNotesProvider(documentId)).value ?? const <Note>[];
    final annotations = ref.read(annotationRepositoryProvider);
    final theme = Theme.of(context);

    // Already ordered by page then creation date, so grouping is a single pass.
    final byPage = <int, List<Note>>{};
    for (final note in notes) {
      byPage.putIfAbsent(note.pageNumber, () => []).add(note);
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Notes')),
      body: notes.isEmpty
          ? const EmptyState(
              icon: Icons.sticky_note_2_outlined,
              title: 'No notes yet',
              message: 'Add a note from the reader to keep a thought against a page.',
            )
          : ListView(
              padding: const EdgeInsets.only(bottom: 24),
              children: [
                for (final entry in byPage.entries) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 18, 16, 6),
                    child: InkWell(
                      onTap: () =>
                          context.push('/reader/$documentId?page=${entry.key}'),
                      child: Text(
                        'Page ${entry.key}',
                        style: theme.textTheme.labelLarge
                            ?.copyWith(color: theme.colorScheme.primary),
                      ),
                    ),
                  ),
                  for (final note in entry.value)
                    Card(
                      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(14, 12, 6, 6),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(note.content, style: theme.textTheme.bodyMedium),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    DateFormatting.longDate(note.updatedAt),
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.edit_outlined, size: 20),
                                  tooltip: 'Edit',
                                  onPressed: () async {
                                    final content = await promptForText(
                                      context,
                                      title: 'Edit note',
                                      initialValue: note.content,
                                      label: 'Note',
                                    );
                                    if (content != null) {
                                      await annotations.updateNote(note.id, content);
                                    }
                                  },
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete_outline, size: 20),
                                  tooltip: 'Delete',
                                  onPressed: () async {
                                    final confirmed = await confirm(
                                      context,
                                      title: 'Delete this note?',
                                      message: 'This cannot be undone.',
                                      confirmLabel: 'Delete',
                                      destructive: true,
                                    );
                                    if (confirmed) await annotations.deleteNote(note.id);
                                  },
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ],
            ),
    );
  }
}
