import 'dart:ui';

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:verengai/core/constants.dart';
import 'package:verengai/data/providers.dart';
import 'package:verengai/core/theme/app_theme.dart';
import 'package:verengai/domain/models/enums.dart';
import 'package:verengai/domain/services/import_pdf_service.dart';
import 'package:verengai/features/import/widgets/share_intent_listener.dart';
import 'package:verengai/features/settings/providers/settings_providers.dart';
import 'package:verengai/app/router.dart';

/// The application root.
///
/// Watches the platform brightness directly rather than handing `themeMode` to [MaterialApp],
/// because Sepia is a third theme rather than a variant of light or dark and has to be resolved
/// here, before the widget tree is built.
class VerengaiApp extends ConsumerStatefulWidget {
  const VerengaiApp({super.key});

  @override
  ConsumerState<VerengaiApp> createState() => _VerengaiAppState();
}

class _VerengaiAppState extends ConsumerState<VerengaiApp> with WidgetsBindingObserver {
  /// Lets an incoming share report itself even though it happens above every Scaffold.
  final _messengerKey = GlobalKey<ScaffoldMessengerState>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangePlatformBrightness() => setState(() {});

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) {
      // The cheapest moment to write the copy that outlives an uninstall: the user is not looking,
      // and everything they just did is finished.
      unawaited(
        ref
            .read(metadataBackupProvider)
            .saveToLibrary(ref.read(libraryStorageProvider)),
      );
      return;
    }
    if (state != AppLifecycleState.resumed) return;
    // Coming back is the moment to catch anything changed in the folder while the app was away.
    // The watcher cannot be relied on for that: shared storage is a FUSE mount, where inotify does
    // not reliably report writes made by other processes.
    ref.invalidate(storageAccessProvider);
    unawaited(ref.read(librarySyncProvider).scan());
  }

  @override
  Widget build(BuildContext context) {
    final preference =
        ref.watch(appThemeModeProvider).value ?? AppThemeMode.system;
    final systemIsDark =
        PlatformDispatcher.instance.platformBrightness == Brightness.dark;

    final mode = switch (preference) {
      AppThemeMode.light => ReaderThemeMode.light,
      AppThemeMode.dark => ReaderThemeMode.dark,
      AppThemeMode.sepia => ReaderThemeMode.sepia,
      AppThemeMode.system =>
        systemIsDark ? ReaderThemeMode.dark : ReaderThemeMode.light,
    };

    final router = ref.watch(routerProvider);

    return MaterialApp.router(
      title: Verengai.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.of(mode),
      scaffoldMessengerKey: _messengerKey,
      routerConfig: router,
      builder: (context, child) => ShareIntentListener(
        onImported: (result) => _announce(router, result),
        child: child ?? const SizedBox.shrink(),
      ),
    );
  }

  /// Reports what became of a shared file.
  ///
  /// A share is something the user did on purpose in another app, so it gets an acknowledgement and
  /// a way straight into the document rather than appearing silently in the library.
  void _announce(GoRouter router, ImportResult result) {
    final (text, openId) = switch (result) {
      ImportAdded(:final title, :final documentId) => ('Added "$title"', documentId),
      ImportDuplicate(:final title, :final documentId) => (
          '"$title" is already in your library',
          documentId,
        ),
      ImportFailed(:final reason) => (reason, null),
    };

    _messengerKey.currentState
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(text),
          action: openId == null
              ? null
              : SnackBarAction(
                  label: 'Read',
                  onPressed: () => router.push('/reader/$openId'),
                ),
        ),
      );
  }
}
