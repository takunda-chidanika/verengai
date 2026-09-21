import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:verengai/core/utils/date_format.dart';
import 'package:verengai/core/widgets/empty_state.dart';
import 'package:verengai/domain/models/document_x.dart';
import 'package:verengai/domain/models/enums.dart';
import 'package:verengai/features/library/widgets/document_actions_sheet.dart';
import 'package:verengai/features/document/providers/document_providers.dart';

/// Everything known about one document, per BRD section 26.
class DocumentDetailsScreen extends ConsumerWidget {
  const DocumentDetailsScreen({super.key, required this.documentId});

  final int documentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final document = ref.watch(documentProvider(documentId)).value;

    if (document == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Details')),
        body: const EmptyState(
          icon: Icons.help_outline,
          title: 'This document is no longer in your library',
        ),
      );
    }

    final theme = Theme.of(context);
    final bookmarks = ref.watch(bookmarkCountProvider(documentId)).value ?? 0;
    final notes = ref.watch(noteCountProvider(documentId)).value ?? 0;
    final highlights = ref.watch(highlightCountProvider(documentId)).value ?? 0;
    final seconds = ref.watch(documentReadingSecondsProvider(documentId)).value ?? 0;
    final folder = ref.watch(documentFolderProvider(document.folderId)).value;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Details'),
        actions: [
          IconButton(
            icon: const Icon(Icons.more_vert),
            tooltip: 'Actions',
            onPressed: () => DocumentActionsSheet.show(context, document),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Text(document.title, style: theme.textTheme.headlineSmall),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  document.status == DocumentStatus.unread
                      ? 'Not started'
                      : '${document.progressPercent}% complete  ·  ${document.pageLabel} pages',
                  style: theme.textTheme.bodyMedium
                      ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(value: document.progress, minHeight: 6),
                ),
              ],
            ),
          ),
          FilledButton.icon(
            onPressed: () => context.push('/reader/${document.id}'),
            icon: const Icon(Icons.menu_book_outlined),
            label: Text(document.isStarted ? 'Continue reading' : 'Start reading'),
          ),
          const SizedBox(height: 8),
          _Row('Status', document.status.label),
          _Row('Folder', folder?.name ?? 'Library root'),
          _Row('Added', DateFormatting.longDate(document.createdAt)),
          _Row(
            'Last opened',
            document.lastOpenedAt == null
                ? 'Never'
                : DateFormatting.longDate(document.lastOpenedAt!),
          ),
          _Row('Reading time', seconds == 0 ? 'None yet' : DateFormatting.duration(seconds)),
          _Row('File', document.fileName),
          _Row('Size', _megabytes(document.fileSizeBytes)),
          const Divider(height: 24),
          _CountTile(
            icon: Icons.bookmark_border,
            label: 'Bookmarks',
            count: bookmarks,
            onTap: () => context.push('/document/$documentId/bookmarks'),
          ),
          _CountTile(
            icon: Icons.sticky_note_2_outlined,
            label: 'Notes',
            count: notes,
            onTap: () => context.push('/document/$documentId/notes'),
          ),
          _CountTile(
            icon: Icons.highlight_alt_outlined,
            label: 'Highlights',
            count: highlights,
            onTap: () => context.push('/document/$documentId/highlights'),
          ),
        ],
      ),
    );
  }

  static String _megabytes(int bytes) {
    if (bytes < 1024) return '$bytes bytes';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(0)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}

class _Row extends StatelessWidget {
  const _Row(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
          ),
          Expanded(child: Text(value, style: theme.textTheme.bodyMedium)),
        ],
      ),
    );
  }
}

class _CountTile extends StatelessWidget {
  const _CountTile({
    required this.icon,
    required this.label,
    required this.count,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
        leading: Icon(icon),
        title: Text(label),
        trailing: Text('$count', style: Theme.of(context).textTheme.titleMedium),
        onTap: count == 0 ? null : onTap,
        enabled: count > 0,
      );
}
