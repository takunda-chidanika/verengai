import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdfrx/pdfrx.dart';

import '../data/providers.dart';
import 'app.dart';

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

      FlutterError.onError = (details) {
        FlutterError.presentError(details);
        debugPrint('Verengai: ${details.exceptionAsString()}');
      };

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
