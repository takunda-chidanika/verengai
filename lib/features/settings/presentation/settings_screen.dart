import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';

import 'package:verengai/core/platform/dnd_channel.dart';
import 'package:verengai/core/widgets/confirm_dialog.dart';
import 'package:verengai/data/files/library_storage.dart';
import 'package:verengai/data/providers.dart';
import 'package:verengai/domain/models/enums.dart';
import 'package:verengai/features/settings/providers/settings_providers.dart';
import 'package:verengai/features/settings/widgets/night_strength_slider.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = ref.watch(appThemeModeProvider).value ?? AppThemeMode.system;
    final keepScreenOn = ref.watch(keepScreenOnPreferenceProvider).value ?? true;
    final orientation =
        ref.watch(defaultOrientationProvider).value ?? OrientationLock.landscape;
    final storage = ref.watch(storageUsedBytesProvider).value;
    final silence = ref.watch(silenceWhileReadingProvider).value ?? false;
    final hasDndAccess = ref.watch(dndAccessProvider).value ?? false;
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
          if (theme == AppThemeMode.night) const NightStrengthSlider(),

          const Divider(),
          const _SectionHeading('Reading'),
          ListTile(
            title: const Text('Open documents in'),
            subtitle: const Text('A document can still be set differently on its own.'),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: SegmentedButton<OrientationLock>(
              segments: const [
                ButtonSegment(
                  value: OrientationLock.landscape,
                  label: Text('Landscape'),
                  icon: Icon(Icons.stay_current_landscape),
                ),
                ButtonSegment(
                  value: OrientationLock.portrait,
                  label: Text('Portrait'),
                  icon: Icon(Icons.stay_current_portrait),
                ),
                ButtonSegment(
                  value: OrientationLock.auto,
                  label: Text('Auto'),
                  icon: Icon(Icons.screen_rotation),
                ),
              ],
              selected: {orientation},
              showSelectedIcon: false,
              onSelectionChanged: (selection) =>
                  preferences.setDefaultOrientation(selection.first),
            ),
          ),
          SwitchListTile(
            value: keepScreenOn,
            onChanged: preferences.setKeepScreenOn,
            title: const Text('Keep the screen on while reading'),
            subtitle: const Text('Stops the display dimming mid-page.'),
          ),

          const Divider(),
          const _SectionHeading('Focus'),
          SwitchListTile(
            value: silence,
            onChanged: (value) => _setSilence(context, ref, value),
            title: const Text('Silence notifications while reading'),
            subtitle: Text(
              silence && !hasDndAccess
                  ? 'Waiting for Do Not Disturb access'
                  : 'Alarms and your priority contacts still come through.',
            ),
          ),
          if (silence && !hasDndAccess)
            ListTile(
              leading: const Icon(Icons.open_in_new),
              title: const Text('Grant Do Not Disturb access'),
              subtitle: const Text(
                'Android only lets an app change this after you allow it in system settings.',
              ),
              onTap: () async {
                await const DndChannel().openAccessSettings();
                ref.invalidate(dndAccessProvider);
              },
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
          ListTile(
            leading: const Icon(Icons.folder_outlined),
            title: const Text('Where your documents live'),
            subtitle: Text(
              'In a folder called ${LibraryStorage.folderName} on this device, arranged into the '
              'same folders you see here. Open it in any file manager, and anything you drop in '
              'shows up in the app.',
            ),
          ),
          const ListTile(
            leading: Icon(Icons.lock_outline),
            title: Text('Everything stays on this device'),
            subtitle: Text(
              'Nothing is uploaded and no account is needed. Because the folder is yours rather '
              'than the app\'s, your documents survive uninstalling Verengai - and other apps with '
              'storage access can see them, as they can any other folder.',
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

  /// Turning this on is the only moment worth prompting for the access.
  ///
  /// The reader never asks: a permission dialog every time a document opens would be its own
  /// distraction, which is precisely what the setting exists to prevent.
  Future<void> _setSilence(BuildContext context, WidgetRef ref, bool value) async {
    await ref.read(preferenceRepositoryProvider).setSilenceWhileReading(value);
    if (!value) return;

    if (await const DndChannel().hasAccess()) {
      ref.invalidate(dndAccessProvider);
      return;
    }
    if (!context.mounted) return;

    final grant = await confirm(
      context,
      title: 'Allow Do Not Disturb?',
      message: 'Android only lets Verengai silence notifications once you allow it in system '
          'settings. Alarms and your priority contacts will still come through, and the setting '
          'is put back the moment you leave the reader.',
      confirmLabel: 'Open settings',
    );
    if (grant) {
      await const DndChannel().openAccessSettings();
      ref.invalidate(dndAccessProvider);
    }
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
        AppThemeMode.night => 'Night - warm and dim',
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
