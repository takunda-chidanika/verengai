import 'package:flutter/material.dart';

/// The "47 / 73" readout at the foot of the reader.
///
/// Deliberately the only thing on that row. BRD section 14 asks for maximum reading area with
/// minimum interference, so the page position gets a pill rather than a full bar.
class PageIndicator extends StatelessWidget {
  const PageIndicator({
    super.key,
    required this.currentPage,
    required this.totalPages,
    this.hasNotes = false,
    this.onTap,
  });

  final int currentPage;
  final int totalPages;

  /// Shows a dot when the current page carries notes, so they are discoverable without opening the
  /// notes list.
  final bool hasNotes;

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      label: totalPages > 0
          ? 'Page $currentPage of $totalPages'
          : 'Page $currentPage',
      button: onTap != null,
      excludeSemantics: true,
      child: Material(
      color: theme.colorScheme.surfaceContainerHigh.withValues(alpha: 0.92),
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  totalPages > 0 ? '$currentPage / $totalPages' : '$currentPage',
                  style: theme.textTheme.labelLarge,
                ),
                if (hasNotes) ...[
                  const SizedBox(width: 8),
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary,
                      shape: BoxShape.circle,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
