import 'package:flutter/material.dart';

import 'package:verengai/core/theme/app_colors.dart';
import 'package:verengai/domain/models/enums.dart';

/// The bar offered when text is selected.
///
/// Replaces pdfrx's built-in context menu, which only knows how to copy. Highlighting is the action
/// a reader actually wants here, so the colours come first and copy sits at the end.
class SelectionToolbar extends StatelessWidget {
  const SelectionToolbar({
    super.key,
    required this.onHighlight,
    required this.onCopy,
    required this.onDismiss,
  });

  /// Called with the chosen colour and whether it should underline rather than fill.
  final void Function(Color colour, HighlightStyle style) onHighlight;

  final VoidCallback onCopy;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Align(
      alignment: Alignment.bottomCenter,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 28),
        child: Material(
          elevation: 4,
          borderRadius: BorderRadius.circular(28),
          color: theme.colorScheme.surfaceContainerHigh,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final entry in _paletteNames.entries)
                  _Swatch(
                    colour: entry.key,
                    label: entry.value,
                    onTap: () => onHighlight(entry.key, HighlightStyle.highlight),
                  ),
                const SizedBox(width: 4),
                VerticalDivider(
                  width: 12,
                  indent: 8,
                  endIndent: 8,
                  color: theme.colorScheme.outlineVariant,
                ),
                IconButton(
                  icon: const Icon(Icons.format_underlined),
                  tooltip: 'Underline',
                  onPressed: () =>
                      onHighlight(AppColors.highlightYellow, HighlightStyle.underline),
                ),
                IconButton(
                  icon: const Icon(Icons.copy_all_outlined),
                  tooltip: 'Copy',
                  onPressed: onCopy,
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  tooltip: 'Clear selection',
                  onPressed: onDismiss,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Names for the palette, so the swatches are reachable without seeing them.
final _paletteNames = <Color, String>{
  AppColors.highlightYellow: 'Yellow',
  AppColors.highlightGreen: 'Green',
  AppColors.highlightBlue: 'Blue',
  AppColors.highlightPink: 'Pink',
};

class _Swatch extends StatelessWidget {
  const _Swatch({required this.colour, required this.label, required this.onTap});

  final Color colour;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3),
        child: Tooltip(
          message: 'Highlight in $label',
          child: InkWell(
            onTap: onTap,
            customBorder: const CircleBorder(),
            child: Container(
              width: 44,
              height: 44,
              padding: const EdgeInsets.all(7),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: colour,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Theme.of(context).colorScheme.outlineVariant,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}
