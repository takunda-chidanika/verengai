import 'package:flutter/material.dart';

import 'package:verengai/core/constants.dart';
import 'package:verengai/core/widgets/verengai_logo.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    TextStyle? muted(TextStyle? style) =>
        style?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    return Scaffold(
      appBar: AppBar(title: const Text('About')),
      // Centred when there is room, scrolling when there is not. The logo and the three blocks of
      // text are taller than a phone held sideways, which is how the app is now usually held.
      body: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const VerengaiLogo.full(size: 148),
                    const SizedBox(height: 24),
                    Text(Verengai.appName, style: theme.textTheme.headlineSmall),
                    const SizedBox(height: 4),
                    Text(
                      Verengai.tagline,
                      style: muted(theme.textTheme.titleSmall),
                    ),
                    const SizedBox(height: 4),
                    Text('Version ${Verengai.version}', style: muted(theme.textTheme.bodySmall)),
                    const SizedBox(height: 28),
                    Text(
                      'Close a book, come back days later, and carry on from the same page, scroll '
                      'position, zoom and theme.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyLarge,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Your documents stay on this device, in a folder you can open. Nothing is '
                      'uploaded, no account is needed, there are no adverts, and your PDFs are '
                      'never modified.',
                      textAlign: TextAlign.center,
                      style: muted(theme.textTheme.bodyMedium),
                    ),
                    const SizedBox(height: 28),
                    Text(
                      Verengai.copyright,
                      textAlign: TextAlign.center,
                      style: muted(theme.textTheme.bodySmall),
                    ),
                    const SizedBox(height: 4),
                    SelectableText(
                      Verengai.sourceUrl,
                      textAlign: TextAlign.center,
                      style: muted(theme.textTheme.bodySmall),
                    ),
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: () => showLicensePage(
                        context: context,
                        applicationName: Verengai.appName,
                        applicationVersion: Verengai.version,
                        applicationLegalese: Verengai.copyright,
                      ),
                      child: const Text('Open-source licences'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
