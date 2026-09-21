import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/providers.dart';
import '../../../domain/models/enums.dart';

final appThemeModeProvider = StreamProvider<AppThemeMode>(
  (ref) => ref.watch(preferenceRepositoryProvider).watchAppTheme(),
);

final libraryViewPreferenceProvider = StreamProvider<LibraryView>(
  (ref) => ref.watch(preferenceRepositoryProvider).watchLibraryView(),
);

final librarySortPreferenceProvider = StreamProvider<LibrarySort>(
  (ref) => ref.watch(preferenceRepositoryProvider).watchLibrarySort(),
);

final keepScreenOnPreferenceProvider = StreamProvider<bool>(
  (ref) => ref.watch(preferenceRepositoryProvider).watchKeepScreenOn(),
);

/// Storage occupied by imported PDFs, shown in Settings.
final storageUsedBytesProvider = FutureProvider.autoDispose<int>(
  (ref) => ref.watch(pdfFileStoreProvider).usedBytes(),
);
