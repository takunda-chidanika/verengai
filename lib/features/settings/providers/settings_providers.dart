import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:verengai/data/providers.dart';
import 'package:verengai/domain/models/enums.dart';
import 'package:verengai/core/platform/dnd_channel.dart';
import 'package:verengai/domain/services/brightness_hold.dart';
import 'package:verengai/domain/services/focus_mode.dart';
import 'package:verengai/domain/services/metadata_backup.dart';

final appThemeModeProvider = StreamProvider<AppThemeMode>(
  (ref) => ref.watch(preferenceRepositoryProvider).watchAppTheme(),
);

final libraryViewPreferenceProvider = StreamProvider<LibraryView>(
  (ref) => ref.watch(preferenceRepositoryProvider).watchLibraryView(),
);

final librarySortPreferenceProvider = StreamProvider<LibrarySort>(
  (ref) => ref.watch(preferenceRepositoryProvider).watchLibrarySort(),
);

/// Which way the reader opens, unless a document overrides it.
final defaultOrientationProvider = StreamProvider<OrientationLock>(
  (ref) => ref.watch(preferenceRepositoryProvider).watchDefaultOrientation(),
);

final nightStrengthProvider = StreamProvider<double>(
  (ref) => ref.watch(preferenceRepositoryProvider).watchNightStrength(),
);

final keepScreenOnPreferenceProvider = StreamProvider<bool>(
  (ref) => ref.watch(preferenceRepositoryProvider).watchKeepScreenOn(),
);

/// Storage occupied by imported PDFs, shown in Settings.
final storageUsedBytesProvider = FutureProvider.autoDispose<int>(
  (ref) => ref.watch(libraryStorageProvider).usedBytes(),
);

final metadataBackupProvider = Provider<MetadataBackup>(
  (ref) => MetadataBackup(
    database: ref.watch(appDatabaseProvider),
    documents: ref.watch(documentRepositoryProvider),
    annotations: ref.watch(annotationRepositoryProvider),
  ),
);

/// Holds the screen brightness steady while the app is open. One instance, because the app shell
/// starts it and the reader layers each document's own brightness on top.
final brightnessHoldProvider = Provider<BrightnessHold>((ref) {
  final hold = BrightnessHold();
  ref.onDispose(hold.dispose);
  return hold;
});

/// Silences notifications while reading. Held for the app's lifetime because the reader engages it
/// and the lifecycle hooks release it, and both need the same instance.
final focusModeProvider = Provider<FocusMode>(
  (ref) => FocusMode(preferences: ref.watch(preferenceRepositoryProvider)),
);

final silenceWhileReadingProvider = StreamProvider<bool>(
  (ref) => ref.watch(preferenceRepositoryProvider).watchSilenceWhileReading(),
);

/// Whether Android has granted Do Not Disturb access.
///
/// Refreshed rather than cached: the user grants it on a system screen and comes back, so the
/// Settings page has to re-ask when it is next looked at.
final dndAccessProvider = FutureProvider.autoDispose<bool>(
  (ref) => const DndChannel().hasAccess(),
);
