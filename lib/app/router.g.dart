// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'router.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The route table.
///
/// Home, Library and Settings live inside a shell so the bottom bar persists and each tab keeps its
/// own navigation stack. Everything else sits outside it: the reader in particular fills the screen
/// and must not have a navigation bar competing with the page, and it is always pushed so that back
/// returns the user to wherever they opened it from.

@ProviderFor(router)
final routerProvider = RouterProvider._();

/// The route table.
///
/// Home, Library and Settings live inside a shell so the bottom bar persists and each tab keeps its
/// own navigation stack. Everything else sits outside it: the reader in particular fills the screen
/// and must not have a navigation bar competing with the page, and it is always pushed so that back
/// returns the user to wherever they opened it from.

final class RouterProvider
    extends $FunctionalProvider<GoRouter, GoRouter, GoRouter>
    with $Provider<GoRouter> {
  /// The route table.
  ///
  /// Home, Library and Settings live inside a shell so the bottom bar persists and each tab keeps its
  /// own navigation stack. Everything else sits outside it: the reader in particular fills the screen
  /// and must not have a navigation bar competing with the page, and it is always pushed so that back
  /// returns the user to wherever they opened it from.
  RouterProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'routerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$routerHash();

  @$internal
  @override
  $ProviderElement<GoRouter> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  GoRouter create(Ref ref) {
    return router(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(GoRouter value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<GoRouter>(value),
    );
  }
}

String _$routerHash() => r'3d8f2550d5e687c143f050fb40a37898a0975bf1';
