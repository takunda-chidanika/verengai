import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';

import '../../../data/providers.dart';
import '../../../domain/models/enums.dart';
import '../providers/settings_providers.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = ref.watch(appThemeModeProvider).value ?? AppThemeMode.system;
    final keepScreenOn = ref.watch(keepScreenOnPreferenceProvider).value ?? true;
    final storage = ref.watch(storageUsedBytesProvider).value;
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
          const _SectionHeading('Storage'),
          ListTile(
            leading: const Icon(Icons.folder_outlined),
            title: const Text('Space used by your documents'),
            subtitle: Text(
              storage == null ? 'Working it out' : _bytes(storage),
            ),
          ),
          const ListTile(
            leading: Icon(Icons.lock_outline),
            title: Text('Everything stays on this device'),
            subtitle: Text(
              'Verengai copies each PDF into its own storage so it can always open it. Nothing '
              'is uploaded and no account is needed.',
            ),
          ),

          const Divider(),
          const _SectionHeading('Backup'),
          ListTile(
            leading: const Icon(Icons.upload_file_outlined),
            title: const Text('Export your reading data'),
            subtitle: const Text(
              'Progress, bookmarks, notes and highlights as a JSON file. The PDFs themselves '
              'are not included.',
            ),
            onTap: () => _export(context, ref),
          ),
          ListTile(
            leading: const Icon(Icons.download_outlined),
            title: const Text('Restore from a backup'),
            subtitle: const Text(
              'Matches documents by their contents, so import the PDFs first.',
            ),
            onTap: () => _import(context, ref),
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

  Future<void> _export(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final file = await ref.read(metadataBackupProvider).export();
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'application/json')],
          subject: 'Verengai reading data',
        ),
      );
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text('Export failed: $error')));
    }
  }

  Future<void> _import(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    final picked = await FilePicker.pickFiles(
      dialogTitle: 'Choose a Verengai backup',
      type: FileType.custom,
      allowedExtensions: const ['json'],
    );
    final path = picked.firstOrNull?.path;
    if (path == null) return;

    final result = await ref.read(metadataBackupProvider).import(File(path));
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          result.failed
              ? 'That file is not a Verengai backup.'
              : [
                  '${result.matched} restored',
                  if (result.skipped > 0) '${result.skipped} skipped, not in your library',
                ].join(', '),
        ),
      ),
    );
  }

  static String _bytes(int bytes) {
    if (bytes < 1024) return '$bytes bytes';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(0)} KB';
    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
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
