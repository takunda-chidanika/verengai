import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../data/providers.dart';
import '../../../domain/models/enums.dart';

part 'settings_providers.g.dart';

@riverpod
Stream<AppThemeMode> appThemeMode(Ref ref) =>
    ref.watch(preferenceRepositoryProvider).watchAppTheme();

@riverpod
Stream<LibraryView> libraryViewPreference(Ref ref) =>
    ref.watch(preferenceRepositoryProvider).watchLibraryView();

@riverpod
Stream<LibrarySort> librarySortPreference(Ref ref) =>
    ref.watch(preferenceRepositoryProvider).watchLibrarySort();

@riverpod
Stream<bool> keepScreenOnPreference(Ref ref) =>
    ref.watch(preferenceRepositoryProvider).watchKeepScreenOn();

/// Storage occupied by imported PDFs, shown in Settings.
@riverpod
Future<int> storageUsedBytes(Ref ref) => ref.watch(pdfFileStoreProvider).usedBytes();
