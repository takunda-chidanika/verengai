import 'package:flutter/material.dart';

import 'package:verengai/core/constants.dart';
import 'package:verengai/core/widgets/verengai_logo.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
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
                      style: theme.textTheme.titleSmall
                          ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                    ),
                    const SizedBox(height: 28),
                    Text(
                      'A simple, private and distraction-free PDF reader. Your documents stay on '
                      'this device - nothing is uploaded, no account is needed, and there are no '
                      'adverts.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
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
