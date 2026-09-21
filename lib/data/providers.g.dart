// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The data layer's wiring, all in one place.
///
/// Every provider here is kept alive for the life of the app. They wrap a single database
/// connection and a handful of stateless repositories; letting them dispose when the last screen
/// looks away would mean tearing down and reopening SQLite as the user moves between tabs.

@ProviderFor(appDatabase)
final appDatabaseProvider = AppDatabaseProvider._();

/// The data layer's wiring, all in one place.
///
/// Every provider here is kept alive for the life of the app. They wrap a single database
/// connection and a handful of stateless repositories; letting them dispose when the last screen
/// looks away would mean tearing down and reopening SQLite as the user moves between tabs.

final class AppDatabaseProvider
    extends $FunctionalProvider<AppDatabase, AppDatabase, AppDatabase>
    with $Provider<AppDatabase> {
  /// The data layer's wiring, all in one place.
  ///
  /// Every provider here is kept alive for the life of the app. They wrap a single database
  /// connection and a handful of stateless repositories; letting them dispose when the last screen
  /// looks away would mean tearing down and reopening SQLite as the user moves between tabs.
  AppDatabaseProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'appDatabaseProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appDatabaseHash();

  @$internal
  @override
  $ProviderElement<AppDatabase> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  AppDatabase create(Ref ref) {
    return appDatabase(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AppDatabase value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AppDatabase>(value),
    );
  }
}

String _$appDatabaseHash() => r'44154e51c3f3079ee293d8ad0ebd1e17cca871ed';

@ProviderFor(documentRepository)
final documentRepositoryProvider = DocumentRepositoryProvider._();

final class DocumentRepositoryProvider
    extends
        $FunctionalProvider<
          DocumentRepository,
          DocumentRepository,
          DocumentRepository
        >
    with $Provider<DocumentRepository> {
  DocumentRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'documentRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$documentRepositoryHash();

  @$internal
  @override
  $ProviderElement<DocumentRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  DocumentRepository create(Ref ref) {
    return documentRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DocumentRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DocumentRepository>(value),
    );
  }
}

String _$documentRepositoryHash() =>
    r'e6f946b7c3ccb3c22113816d1f970d52bfb0808c';

@ProviderFor(folderRepository)
final folderRepositoryProvider = FolderRepositoryProvider._();

final class FolderRepositoryProvider
    extends
        $FunctionalProvider<
          FolderRepository,
          FolderRepository,
          FolderRepository
        >
    with $Provider<FolderRepository> {
  FolderRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'folderRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$folderRepositoryHash();

  @$internal
  @override
  $ProviderElement<FolderRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  FolderRepository create(Ref ref) {
    return folderRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(FolderRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<FolderRepository>(value),
    );
  }
}

String _$folderRepositoryHash() => r'7104ce3cf89818dc65c3949c81e46ffa18a7e90a';

@ProviderFor(annotationRepository)
final annotationRepositoryProvider = AnnotationRepositoryProvider._();

final class AnnotationRepositoryProvider
    extends
        $FunctionalProvider<
          AnnotationRepository,
          AnnotationRepository,
          AnnotationRepository
        >
    with $Provider<AnnotationRepository> {
  AnnotationRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'annotationRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$annotationRepositoryHash();

  @$internal
  @override
  $ProviderElement<AnnotationRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  AnnotationRepository create(Ref ref) {
    return annotationRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AnnotationRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AnnotationRepository>(value),
    );
  }
}

String _$annotationRepositoryHash() =>
    r'1fb39e9322fc18b5d8682056db923bd5335ba6db';

@ProviderFor(readingStateRepository)
final readingStateRepositoryProvider = ReadingStateRepositoryProvider._();

final class ReadingStateRepositoryProvider
    extends
        $FunctionalProvider<
          ReadingStateRepository,
          ReadingStateRepository,
          ReadingStateRepository
        >
    with $Provider<ReadingStateRepository> {
  ReadingStateRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'readingStateRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$readingStateRepositoryHash();

  @$internal
  @override
  $ProviderElement<ReadingStateRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ReadingStateRepository create(Ref ref) {
    return readingStateRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ReadingStateRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ReadingStateRepository>(value),
    );
  }
}

String _$readingStateRepositoryHash() =>
    r'2721a3a04efb45561b91c2b949b016dd0cc5c366';

@ProviderFor(sessionRepository)
final sessionRepositoryProvider = SessionRepositoryProvider._();

final class SessionRepositoryProvider
    extends
        $FunctionalProvider<
          SessionRepository,
          SessionRepository,
          SessionRepository
        >
    with $Provider<SessionRepository> {
  SessionRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'sessionRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$sessionRepositoryHash();

  @$internal
  @override
  $ProviderElement<SessionRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  SessionRepository create(Ref ref) {
    return sessionRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SessionRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SessionRepository>(value),
    );
  }
}

String _$sessionRepositoryHash() => r'a77ed1ff3157b4b7dd85dee17cefa5a499f7bc8e';

@ProviderFor(preferenceRepository)
final preferenceRepositoryProvider = PreferenceRepositoryProvider._();

final class PreferenceRepositoryProvider
    extends
        $FunctionalProvider<
          PreferenceRepository,
          PreferenceRepository,
          PreferenceRepository
        >
    with $Provider<PreferenceRepository> {
  PreferenceRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'preferenceRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$preferenceRepositoryHash();

  @$internal
  @override
  $ProviderElement<PreferenceRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  PreferenceRepository create(Ref ref) {
    return preferenceRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PreferenceRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PreferenceRepository>(value),
    );
  }
}

String _$preferenceRepositoryHash() =>
    r'de589248c2531e7cf7b5789a2d2a34496fb9171f';

@ProviderFor(pdfFileStore)
final pdfFileStoreProvider = PdfFileStoreProvider._();

final class PdfFileStoreProvider
    extends $FunctionalProvider<PdfFileStore, PdfFileStore, PdfFileStore>
    with $Provider<PdfFileStore> {
  PdfFileStoreProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pdfFileStoreProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pdfFileStoreHash();

  @$internal
  @override
  $ProviderElement<PdfFileStore> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  PdfFileStore create(Ref ref) {
    return pdfFileStore(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PdfFileStore value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PdfFileStore>(value),
    );
  }
}

String _$pdfFileStoreHash() => r'fb51103fec830694c65d91f4c4985f1c7fad5ca5';
