import 'package:flutter/material.dart';

/// A small circular progress indicator with the percentage inside.
///
/// Used on library tiles, where a linear bar would compete with the title for horizontal space.
class ProgressRing extends StatelessWidget {
  const ProgressRing({
    super.key,
    required this.progress,
    this.size = 40,
    this.strokeWidth = 3,
    this.showLabel = true,
  });

  final double progress;
  final double size;
  final double strokeWidth;
  final bool showLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      label: '${(progress * 100).round()} percent read',
      excludeSemantics: true,
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            SizedBox.expand(
              child: CircularProgressIndicator(
                value: progress.clamp(0.0, 1.0),
                strokeWidth: strokeWidth,
                backgroundColor: theme.colorScheme.outlineVariant,
                strokeCap: StrokeCap.round,
              ),
            ),
            if (showLabel)
              Text(
                '${(progress * 100).round()}',
                style: theme.textTheme.labelSmall?.copyWith(
                  fontSize: size * 0.28,
                  fontWeight: FontWeight.w600,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
