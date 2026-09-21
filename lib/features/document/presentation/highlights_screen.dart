import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:verengai/core/widgets/empty_state.dart';
import 'package:verengai/data/providers.dart';
import 'package:verengai/domain/models/enums.dart';
import 'package:verengai/features/document/providers/document_providers.dart';

/// Every highlight and underline in one document, per BRD section 20.
class HighlightsScreen extends ConsumerWidget {
  const HighlightsScreen({super.key, required this.documentId});

  final int documentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final highlights = ref.watch(documentHighlightsProvider(documentId)).value ?? const [];
    final annotations = ref.read(annotationRepositoryProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Highlights')),
      body: highlights.isEmpty
          ? const EmptyState(
              icon: Icons.highlight_alt_outlined,
              title: 'No highlights yet',
              message: 'Select text while reading to highlight or underline it.',
            )
          : ListView.separated(
              itemCount: highlights.length,
              separatorBuilder: (context, index) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final highlight = highlights[index];
                return Dismissible(
                  key: ValueKey(highlight.id),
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
                  onDismissed: (_) => annotations.deleteHighlight(highlight.id),
                  child: ListTile(
                    leading: Container(
                      width: 18,
                      height: 18,
                      decoration: BoxDecoration(
                        color: Color(highlight.colour),
                        shape: BoxShape.circle,
                        border: Border.all(color: theme.colorScheme.outlineVariant),
                      ),
                    ),
                    title: Text(
                      highlight.selectedText,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        decoration: highlight.style == HighlightStyle.underline
                            ? TextDecoration.underline
                            : null,
                      ),
                    ),
                    subtitle: Text('Page ${highlight.pageNumber}'),
                    onTap: () => context.push(
                      '/reader/$documentId?page=${highlight.pageNumber}',
                    ),
                  ),
                );
              },
            ),
    );
  }
}
