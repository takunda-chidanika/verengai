import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:verengai/core/theme/reader_theme.dart';
import 'package:verengai/data/providers.dart';
import 'package:verengai/data/repositories/preference_repository.dart';
import 'package:verengai/features/settings/providers/settings_providers.dart';

/// How warm and dim the night theme is, from a soft warm page to deep amber.
///
/// One preference shared by every document, so it appears both in a book's reading settings and
/// under the app-wide theme. It writes as it moves, like the brightness slider, so the page behind
/// the sheet changes under the reader's finger.
class NightStrengthSlider extends ConsumerWidget {
  const NightStrengthSlider({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strength =
        ref.watch(nightStrengthProvider).value ?? PreferenceRepository.defaultNightStrength;
    final preferences = ref.watch(preferenceRepositoryProvider);
    final theme = Theme.of(context);

    return ListTile(
      title: const Text('Night strength'),
      subtitle: Row(
        children: [
          _End(colour: ReaderTheme.nightWarm, label: 'Warm', theme: theme),
          Expanded(
            child: Slider(
              value: strength,
              label: 'Night strength',
              onChanged: preferences.setNightStrength,
            ),
          ),
          _End(colour: ReaderTheme.nightDeep, label: 'Deep', theme: theme),
        ],
      ),
    );
  }
}

/// A swatch and word at each end of the slider, so the direction reads without explanation.
class _End extends StatelessWidget {
  const _End({required this.colour, required this.label, required this.theme});

  final Color colour;
  final String label;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: colour,
              shape: BoxShape.circle,
              border: Border.all(color: theme.colorScheme.outlineVariant),
            ),
            child: const SizedBox.square(dimension: 14),
          ),
          Text(label, style: theme.textTheme.labelSmall),
        ],
      );
}
