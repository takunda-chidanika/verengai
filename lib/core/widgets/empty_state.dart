import 'package:flutter/material.dart';

import 'package:verengai/core/widgets/verengai_logo.dart';

/// The placeholder shown when a list has nothing in it.
///
/// BRD section 35 puts an empty library at the very start of the first-use journey, so this is the
/// first screen a new user meets - it carries the brand and points at the one action worth taking.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.title,
    this.message,
    this.icon,
    this.showLogo = false,
    this.action,
  });

  final String title;
  final String? message;
  final IconData? icon;

  /// Uses the Verengai mark instead of an icon.
  final bool showLogo;

  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Centred when there is room, scrolling when there is not. A fixed Column cannot shrink, so on
    // a phone held sideways - which is how the reader now opens - or with the system font turned
    // up, the message and its button used to run off the bottom.
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (showLogo)
                    const VerengaiLogo.mark(size: 104, muted: true)
                  else if (icon != null)
                    Icon(icon, size: 56, color: theme.colorScheme.onSurfaceVariant),
                  const SizedBox(height: 20),
                  Text(
                    title,
                    style: theme.textTheme.titleMedium,
                    textAlign: TextAlign.center,
                  ),
                  if (message != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      message!,
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                      textAlign: TextAlign.center,
                    ),
                  ],
                  if (action != null) ...[
                    const SizedBox(height: 24),
                    action!,
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
