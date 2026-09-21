import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../data/providers.dart';
import '../../../domain/models/enums.dart';
import '../providers/settings_providers.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = ref.watch(appThemeModeProvider).value ?? AppThemeMode.system;
    final keepScreenOn = ref.watch(keepScreenOnPreferenceProvider).value ?? true;
    final preferences = ref.watch(preferenceRepositoryProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          const _SectionHeading('Appearance'),
          RadioGroup<AppThemeMode>(
            groupValue: theme,
            onChanged: (value) {
              if (value != null) preferences.setAppTheme(value);
            },
            child: Column(
              children: [
                for (final mode in AppThemeMode.values)
                  RadioListTile<AppThemeMode>(
                    value: mode,
                    title: Text(_themeLabel(mode)),
                  ),
              ],
            ),
          ),
          const Divider(),
          const _SectionHeading('Reading'),
          SwitchListTile(
            value: keepScreenOn,
            onChanged: preferences.setKeepScreenOn,
            title: const Text('Keep the screen on while reading'),
            subtitle: const Text('Stops the display dimming mid-page.'),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text('About Verengai'),
            onTap: () => context.push('/settings/about'),
          ),
        ],
      ),
    );
  }

  static String _themeLabel(AppThemeMode mode) => switch (mode) {
        AppThemeMode.system => 'Follow the system',
        AppThemeMode.light => 'Light',
        AppThemeMode.dark => 'Dark',
        AppThemeMode.sepia => 'Sepia',
      };
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
      child: Text(
        label,
        style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.primary),
      ),
    );
  }
}
