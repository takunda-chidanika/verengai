import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:verengai/core/theme/app_theme.dart';
import 'package:verengai/data/providers.dart';
import 'package:verengai/domain/models/enums.dart';
import 'package:verengai/features/reader/providers/reader_providers.dart';
import 'package:verengai/features/settings/providers/settings_providers.dart';
import 'package:verengai/features/settings/widgets/night_strength_slider.dart';

/// Per-document reading preferences.
///
/// Everything here is saved against this document alone, which is BRD section 16: turning one book
/// sepia should not turn every paper sepia. Each control writes the moment it is touched rather than
/// on a Done button - these are deliberate choices, and losing them to a stray back gesture would be
/// its own small betrayal.
class ReaderSettingsSheet extends ConsumerWidget {
  const ReaderSettingsSheet({super.key, required this.documentId});

  final int documentId;

  static Future<void> show(BuildContext context, int documentId) => showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        isScrollControlled: true,
        builder: (context) => ReaderSettingsSheet(documentId: documentId),
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(readerSettingsProvider(documentId)).value;
    final reading = ref.read(readingStateRepositoryProvider);
    final theme = Theme.of(context);

    final readerTheme = settings?.theme;
    final mode = settings?.pageMode ?? PageMode.continuous;
    final orientation = settings?.orientation ?? OrientationLock.auto;
    final invert = settings?.invertPages ?? true;
    final brightness = settings?.brightness;

    // "App" can land on night too, and then the strength slider is just as relevant.
    final effectiveTheme = readerTheme ??
        AppTheme.resolve(
          ref.watch(appThemeModeProvider).value ?? AppThemeMode.system,
          systemIsDark: MediaQuery.platformBrightnessOf(context) == Brightness.dark,
        );

    return SafeArea(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Heading('Reading theme', theme),
            // Chips rather than a segmented button: five options do not fit one row on a narrow
            // phone at a large text size, and chips wrap where segments would overflow.
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final choice in <ReaderThemeMode?>[null, ...ReaderThemeMode.values])
                    ChoiceChip(
                      label: Text(choice?.label ?? 'App'),
                      selected: readerTheme == choice,
                      showCheckmark: false,
                      onSelected: (_) => reading.setTheme(documentId, choice),
                    ),
                ],
              ),
            ),
            if (effectiveTheme == ReaderThemeMode.night) const NightStrengthSlider(),
            if (readerTheme == ReaderThemeMode.dark)
              SwitchListTile(
                value: invert,
                onChanged: (value) => reading.setInvertPages(documentId, value),
                title: const Text('Invert page colours'),
                subtitle: const Text(
                  'Best for text. Turn it off for scanned pages and colour figures.',
                ),
              ),

            const Divider(height: 24),
            _Heading('Layout', theme),
            SwitchListTile(
              value: mode == PageMode.single,
              onChanged: (single) => reading.setPageMode(
                documentId,
                single ? PageMode.single : PageMode.continuous,
              ),
              title: const Text('One page at a time'),
              subtitle: const Text('Instead of a continuous scroll'),
            ),
            const Divider(height: 24),
            _Heading('Screen', theme),
            ListTile(
              title: const Text('Brightness'),
              subtitle: Row(
                children: [
                  Expanded(
                    child: Slider(
                      value: brightness ?? 0.5,
                      onChanged: (value) => reading.setBrightness(documentId, value),
                    ),
                  ),
                  TextButton(
                    // Null hands control back to the system rather than pinning a value, which
                    // matters outdoors where automatic brightness is doing something useful.
                    onPressed: () => reading.setBrightness(documentId, null),
                    child: const Text('System'),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: SegmentedButton<OrientationLock>(
                segments: const [
                  ButtonSegment(
                    value: OrientationLock.auto,
                    label: Text('Default'),
                    icon: Icon(Icons.screen_rotation),
                  ),
                  ButtonSegment(
                    value: OrientationLock.portrait,
                    label: Text('Portrait'),
                    icon: Icon(Icons.stay_current_portrait),
                  ),
                  ButtonSegment(
                    value: OrientationLock.landscape,
                    label: Text('Landscape'),
                    icon: Icon(Icons.stay_current_landscape),
                  ),
                ],
                selected: {orientation},
                showSelectedIcon: false,
                onSelectionChanged: (selection) =>
                    reading.setOrientation(documentId, selection.first),
              ),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.label, this.theme);

  final String label;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        child: Text(
          label,
          style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.primary),
        ),
      );
}
