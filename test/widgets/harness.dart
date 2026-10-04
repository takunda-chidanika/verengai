import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:verengai/core/theme/app_theme.dart';
import 'package:verengai/data/db/app_database.dart';
import 'package:verengai/data/providers.dart';
import 'package:verengai/domain/models/enums.dart';

/// The sizes every widget has to survive.
///
/// Landscape matters most now that the reader opens that way: a phone on its side has barely 360dp
/// of height, which is where columns of text and buttons run out of room. The enlarged text scale
/// is here because a reader who has turned the system font up is exactly the reader this app is for,
/// and 1.5x is the most common cause of a row overflowing.
const layoutCases = <String, (Size, double)>{
  'small phone portrait': (Size(360, 640), 1.0),
  'tall phone portrait': (Size(411, 914), 1.0),
  'small phone landscape': (Size(640, 360), 1.0),
  'wide phone landscape': (Size(914, 411), 1.0),
  'small phone portrait, large text': (Size(360, 640), 1.5),
  'small phone landscape, large text': (Size(640, 360), 1.5),
};

/// Renders [build] at every size in [layoutCases] and fails on the first overflow.
///
/// Flutter reports an overflowing row or column through `FlutterError` while painting, which the
/// test binding records. Checking it after each frame turns a stripe the user has to notice on a
/// device into a named test failure.
Future<void> expectLaysOut(
  WidgetTester tester,
  Widget Function() build, {
  Map<String, (Size, double)> cases = layoutCases,
  AppDatabase? database,
  Widget Function(Widget child)? scope,
}) async {
  addTearDown(tester.view.reset);

  final failures = <String>[];

  for (final entry in cases.entries) {
    final (size, textScale) = entry.value;

    // A device pixel ratio of 1 keeps logical and physical pixels the same, so a failure reports
    // the size in the units the layout was written in.
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;

    await tester.pumpWidget(
      _wrap(build(), textScale, database: database, scope: scope),
    );
    // Not pumpAndSettle: a progress indicator never settles, and an empty state that spins forever
    // would hang the suite rather than fail it.
    await tester.pump(const Duration(milliseconds: 350));

    final error = tester.takeException();
    if (error != null) {
      failures.add('  - ${entry.key} '
          '(${size.width.toInt()}x${size.height.toInt()}, text ${textScale}x):\n'
          '      ${_firstLine(error)}');
    }
  }

  // Unmount, so a widget holding a periodic timer - the reading clock, for one - gets to cancel it
  // in dispose. Without this the binding reports a pending timer instead of a layout result.
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump();

  if (failures.isNotEmpty) {
    fail('Layout failed in ${failures.length} of ${cases.length} cases:\n'
        '${failures.join('\n')}');
  }
}

String _firstLine(Object error) {
  final text = error is FlutterError ? error.message : error.toString();
  return text.split('\n').first.trim();
}

Widget _wrap(
  Widget child,
  double textScale, {
  AppDatabase? database,
  Widget Function(Widget child)? scope,
}) {
  final app = MaterialApp(
    theme: AppTheme.of(ReaderThemeMode.light),
    home: Builder(
      // copyWith rather than a fresh MediaQueryData, which would discard the size set above.
      builder: (context) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child,
      ),
    ),
  );

  // A bespoke scope wins, for the few widgets that need more than a database.
  if (scope != null) return scope(app);
  if (database == null) return app;

  return ProviderScope(
    overrides: [appDatabaseProvider.overrideWithValue(database)],
    child: app,
  );
}

/// An in-memory database, closed when the test ends.
AppDatabase testDatabase() {
  final db = AppDatabase.forTesting(NativeDatabase.memory());
  addTearDown(db.close);
  return db;
}

/// A document to render.
///
/// The default title is long on purpose: a realistic postgraduate filename is nothing like "Test",
/// and a short title hides exactly the overflow this suite is looking for.
Document sampleDocument({
  int id = 1,
  String? title,
  DocumentStatus status = DocumentStatus.reading,
  int totalPages = 412,
  int currentPage = 137,
  bool isFavourite = false,
  DateTime? lastOpenedAt,
  DateTime? missingSince,
}) {
  final now = DateTime(2026, 3, 14, 9, 30);
  return Document(
    id: id,
    title: title ??
        'Rethinking Institutional Capacity in Sub-Saharan Higher Education: '
            'A Longitudinal Study (2009-2024)',
    fileName: 'rethinking-institutional-capacity-2009-2024-final-revision.pdf',
    filePath: '/storage/emulated/0/Verengai/Coursework/rethinking.pdf',
    fileHash: 'hash-$id',
    fileSizeBytes: 18 * 1024 * 1024,
    folderId: 1,
    status: status,
    isFavourite: isFavourite,
    totalPages: totalPages,
    currentPage: currentPage,
    maxPageReached: currentPage,
    lastOpenedAt: lastOpenedAt ?? now,
    completedAt: status == DocumentStatus.completed ? now : null,
    missingSince: missingSince,
    createdAt: now,
    updatedAt: now,
  );
}
