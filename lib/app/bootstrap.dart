import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdfrx/pdfrx.dart';

import 'package:verengai/data/providers.dart';
import 'package:verengai/features/settings/providers/settings_providers.dart';
import 'package:verengai/app/app.dart';

/// Starts the app.
///
/// Everything that must happen before the first frame happens here and nowhere else, so there is a
/// single place to look when startup misbehaves. Errors are caught in a guarded zone because an
/// uncaught async failure during a PDF import should surface as a message rather than a silent
/// no-op.
Future<void> bootstrap() async {
  await runZonedGuarded(
    () async {
      WidgetsFlutterBinding.ensureInitialized();

      // Loads the bundled PDFium library. Must run before any PDF is opened.
      await pdfrxFlutterInitialize();

      final container = ProviderContainer();

      // A session left open by a crash or a background kill would otherwise sit in the database
      // forever and skew every statistic that reads it.
      unawaited(
        container.read(sessionRepositoryProvider).closeOrphans().catchError((Object error) {
          debugPrint('Verengai: could not close orphaned sessions: $error');
          return 0;
        }),
      );

      // If the app died while holding the phone silent, put the interruption filter back. Nothing
      // on screen would otherwise explain why notifications had stopped arriving.
      unawaited(() async {
        try {
          if (await container.read(focusModeProvider).recoverIfNeeded()) {
            debugPrint('Verengai: restored an interruption filter left over from a crash');
          }
        } catch (error) {
          debugPrint('Verengai: could not restore the interruption filter: $error');
        }
      }());

      FlutterError.onError = (details) {
        FlutterError.presentError(details);
        debugPrint('Verengai: ${details.exceptionAsString()}');
      };

      // A red error box in a released reader is worse than useless - it tells the user nothing and
      // looks like the app has broken beyond repair. In debug it stays, because that is where it
      // does its job.
      if (kReleaseMode) {
        ErrorWidget.builder = (details) => const _SomethingWentWrong();
      }

      // The folder is the truth, so the library is reconciled against it before anything is shown,
      // and then watched while the app runs.
      unawaited(() async {
        try {
          final sync = container.read(librarySyncProvider);
          // Anything still in the app's own storage from before the move comes across first,
          // otherwise the scan would see those rows as having no file.
          await sync.relocateLegacy();
          await sync.scan();
          // The scan has just rebuilt the documents from the files on disk. Anything the reader had
          // built up around them - progress, notes, highlights, history - is restored onto those by
          // content, which is what makes a reinstall pick up where the last install left off.
          await container
              .read(metadataBackupProvider)
              .restoreFromLibrary(container.read(libraryStorageProvider));
          await sync.watch();
        } catch (error) {
          debugPrint('Verengai: could not sync the library folder: $error');
        }
      }());

      runApp(
        UncontrolledProviderScope(
          container: container,
          child: const VerengaiApp(),
        ),
      );
    },
    (error, stack) => debugPrint('Verengai: uncaught error: $error\n$stack'),
  );
}

/// Replaces Flutter's red error box in release builds.
class _SomethingWentWrong extends StatelessWidget {
  const _SomethingWentWrong();

  @override
  Widget build(BuildContext context) {
    return const Material(
      child: Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Something went wrong drawing this screen. Going back and returning usually clears it.',
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
