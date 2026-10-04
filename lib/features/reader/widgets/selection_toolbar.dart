import 'package:flutter/material.dart';

import 'package:verengai/core/theme/app_colors.dart';
import 'package:verengai/domain/models/enums.dart';

/// The bar offered when text is selected.
///
/// Three controls, not seven. Copy comes first and is the only one that carries a label, because
/// copying is what selecting text is usually for - having to pick it out of a row of colour swatches
/// made the common case the fiddly one.
///
/// Highlighting stays one tap in its default colour. The other colours and underline sit behind a
/// long-press, which keeps them without putting five paint buttons between the reader and Copy.
class SelectionToolbar extends StatefulWidget {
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
  State<SelectionToolbar> createState() => _SelectionToolbarState();
}

class _SelectionToolbarState extends State<SelectionToolbar> {
  /// Whether the bar is showing the palette instead of its three usual controls.
  bool _showPalette = false;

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
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            child: AnimatedSize(
              duration: const Duration(milliseconds: 140),
              curve: Curves.easeOut,
              child: _showPalette ? _palette(theme) : _actions(theme),
            ),
          ),
        ),
      ),
    );
  }

  Widget _actions(ThemeData theme) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Labelled, because it is the action the gesture is usually for.
          TextButton.icon(
            icon: const Icon(Icons.copy_all_outlined, size: 20),
            label: const Text('Copy'),
            onPressed: widget.onCopy,
          ),
          VerticalDivider(
            width: 10,
            indent: 8,
            endIndent: 8,
            color: theme.colorScheme.outlineVariant,
          ),
          IconButton(
            icon: const Icon(Icons.border_color_outlined),
            tooltip: 'Highlight — hold for colours',
            onPressed: () =>
                widget.onHighlight(AppColors.highlightYellow, HighlightStyle.highlight),
            // The palette is here rather than on the bar, so Copy stays one tap away.
            onLongPress: () => setState(() => _showPalette = true),
          ),
          IconButton(
            icon: const Icon(Icons.close),
            tooltip: 'Clear selection',
            onPressed: widget.onDismiss,
          ),
        ],
      );

  Widget _palette(ThemeData theme) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            icon: const Icon(Icons.chevron_left),
            tooltip: 'Back',
            onPressed: () => setState(() => _showPalette = false),
          ),
          for (final entry in _paletteNames.entries)
            _Swatch(
              colour: entry.key,
              label: entry.value,
              onTap: () => widget.onHighlight(entry.key, HighlightStyle.highlight),
            ),
          VerticalDivider(
            width: 10,
            indent: 8,
            endIndent: 8,
            color: theme.colorScheme.outlineVariant,
          ),
          IconButton(
            icon: const Icon(Icons.format_underlined),
            tooltip: 'Underline',
            onPressed: () =>
                widget.onHighlight(AppColors.highlightYellow, HighlightStyle.underline),
          ),
        ],
      );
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
        padding: const EdgeInsets.symmetric(horizontal: 2),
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
