// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'settings_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(appThemeMode)
final appThemeModeProvider = AppThemeModeProvider._();

final class AppThemeModeProvider
    extends
        $FunctionalProvider<
          AsyncValue<AppThemeMode>,
          AppThemeMode,
          Stream<AppThemeMode>
        >
    with $FutureModifier<AppThemeMode>, $StreamProvider<AppThemeMode> {
  AppThemeModeProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'appThemeModeProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appThemeModeHash();

  @$internal
  @override
  $StreamProviderElement<AppThemeMode> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<AppThemeMode> create(Ref ref) {
    return appThemeMode(ref);
  }
}

String _$appThemeModeHash() => r'da45ab99a0f4d6053b678b032229a79bd6207cf0';

@ProviderFor(libraryViewPreference)
final libraryViewPreferenceProvider = LibraryViewPreferenceProvider._();

final class LibraryViewPreferenceProvider
    extends
        $FunctionalProvider<
          AsyncValue<LibraryView>,
          LibraryView,
          Stream<LibraryView>
        >
    with $FutureModifier<LibraryView>, $StreamProvider<LibraryView> {
  LibraryViewPreferenceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'libraryViewPreferenceProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$libraryViewPreferenceHash();

  @$internal
  @override
  $StreamProviderElement<LibraryView> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<LibraryView> create(Ref ref) {
    return libraryViewPreference(ref);
  }
}

String _$libraryViewPreferenceHash() =>
    r'327d3601a18413c4660bd29437f3758bb8138679';

@ProviderFor(librarySortPreference)
final librarySortPreferenceProvider = LibrarySortPreferenceProvider._();

final class LibrarySortPreferenceProvider
    extends
        $FunctionalProvider<
          AsyncValue<LibrarySort>,
          LibrarySort,
          Stream<LibrarySort>
        >
    with $FutureModifier<LibrarySort>, $StreamProvider<LibrarySort> {
  LibrarySortPreferenceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'librarySortPreferenceProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$librarySortPreferenceHash();

  @$internal
  @override
  $StreamProviderElement<LibrarySort> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<LibrarySort> create(Ref ref) {
    return librarySortPreference(ref);
  }
}

String _$librarySortPreferenceHash() =>
    r'c533fd5614f97fee41a13ce7680c4863c39b2fc1';

@ProviderFor(keepScreenOnPreference)
final keepScreenOnPreferenceProvider = KeepScreenOnPreferenceProvider._();

final class KeepScreenOnPreferenceProvider
    extends $FunctionalProvider<AsyncValue<bool>, bool, Stream<bool>>
    with $FutureModifier<bool>, $StreamProvider<bool> {
  KeepScreenOnPreferenceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'keepScreenOnPreferenceProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$keepScreenOnPreferenceHash();

  @$internal
  @override
  $StreamProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<bool> create(Ref ref) {
    return keepScreenOnPreference(ref);
  }
}

String _$keepScreenOnPreferenceHash() =>
    r'71333df7dc5e688262014552791d7ab05350c57a';

/// Storage occupied by imported PDFs, shown in Settings.

@ProviderFor(storageUsedBytes)
final storageUsedBytesProvider = StorageUsedBytesProvider._();

/// Storage occupied by imported PDFs, shown in Settings.

final class StorageUsedBytesProvider
    extends $FunctionalProvider<AsyncValue<int>, int, FutureOr<int>>
    with $FutureModifier<int>, $FutureProvider<int> {
  /// Storage occupied by imported PDFs, shown in Settings.
  StorageUsedBytesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'storageUsedBytesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$storageUsedBytesHash();

  @$internal
  @override
  $FutureProviderElement<int> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<int> create(Ref ref) {
    return storageUsedBytes(ref);
  }
}

String _$storageUsedBytesHash() => r'5d1d6bce7fdd8578f6f3127d2d9d69ac65d092a0';
