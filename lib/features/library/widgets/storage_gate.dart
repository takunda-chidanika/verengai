import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:verengai/core/platform/storage_channel.dart';
import 'package:verengai/core/widgets/empty_state.dart';
import 'package:verengai/data/files/library_storage.dart';
import 'package:verengai/data/providers.dart';

/// Shown in place of the library when the app cannot reach its folder.
///
/// It explains and offers the one action that helps, rather than nagging. Nothing is deleted and no
/// row is touched while access is missing - the library is simply not readable, which is a different
/// thing from being empty, and the two must never look the same.
class StorageGate extends ConsumerWidget {
  const StorageGate({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final granted = ref.watch(storageAccessProvider).value;

    // Unknown yet: show the library rather than flashing a permission screen at someone who has
    // already granted it.
    if (granted == null || granted) return child;

    return EmptyState(
      icon: Icons.folder_off_outlined,
      title: 'Verengai cannot reach its folder',
      message: 'Your documents live in a folder called ${LibraryStorage.folderName} on this device, '
          'so you can open them in any file manager. Android needs your permission for an app to '
          'use a folder like that.',
      action: FilledButton.icon(
        onPressed: () async {
          await const StorageChannel().openAccessSettings();
          ref.invalidate(storageAccessProvider);
        },
        icon: const Icon(Icons.open_in_new),
        label: const Text('Allow access'),
      ),
    );
  }
}
