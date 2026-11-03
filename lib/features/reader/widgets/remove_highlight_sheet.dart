import 'package:flutter/material.dart';

import 'package:verengai/data/db/app_database.dart';

/// Asks whether to remove [highlight], from a strip along the bottom of the screen.
///
/// This used to be the shared centred dialog, which printed the whole passage - a long highlight
/// made it fill the screen over the very text being read. Long-press is also how a new selection
/// starts, so it kept turning up mid-highlight. A two-line strip at the bottom leaves the page in
/// view and is out of the way when it was not wanted.
Future<bool> confirmRemoveHighlight(BuildContext context, Highlight highlight) async {
  final result = await showModalBottomSheet<bool>(
    context: context,
    // A light scrim, so the page above is still readable.
    barrierColor: Colors.black12,
    builder: (context) => RemoveHighlightStrip(
      text: highlight.selectedText,
      colour: Color(highlight.colour),
      onRemove: () => Navigator.of(context).pop(true),
      onCancel: () => Navigator.of(context).pop(false),
    ),
  );
  return result ?? false;
}

/// The content of [confirmRemoveHighlight], separate so it can be laid out in tests.
class RemoveHighlightStrip extends StatelessWidget {
  const RemoveHighlightStrip({
    super.key,
    required this.text,
    required this.colour,
    required this.onRemove,
    required this.onCancel,
  });

  final String text;
  final Color colour;
  final VoidCallback onRemove;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 4, right: 10),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: colour,
                      shape: BoxShape.circle,
                      border: Border.all(color: theme.colorScheme.outlineVariant),
                    ),
                    child: const SizedBox.square(dimension: 12),
                  ),
                ),
                Expanded(
                  child: Text(
                    text,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
              ],
            ),
            OverflowBar(
              alignment: MainAxisAlignment.end,
              children: [
                TextButton(onPressed: onCancel, child: const Text('Cancel')),
                TextButton(
                  onPressed: onRemove,
                  style: TextButton.styleFrom(foregroundColor: theme.colorScheme.error),
                  child: const Text('Remove highlight'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
