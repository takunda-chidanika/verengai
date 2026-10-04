import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:verengai/data/db/app_database.dart';
import 'package:verengai/data/providers.dart';
import 'package:verengai/domain/models/enums.dart';
import 'package:verengai/domain/models/stats_summary.dart';
import 'package:verengai/features/document/presentation/document_details_screen.dart';
import 'package:verengai/features/document/providers/document_providers.dart';
import 'package:verengai/features/home/presentation/home_screen.dart';
import 'package:verengai/features/library/presentation/folder_screen.dart';
import 'package:verengai/features/library/presentation/library_screen.dart';
import 'package:verengai/features/library/presentation/library_search_screen.dart';
import 'package:verengai/features/library/providers/folder_providers.dart';
import 'package:verengai/features/library/providers/library_providers.dart';
import 'package:verengai/features/library/widgets/storage_gate.dart';
import 'package:verengai/features/reader/widgets/reading_status.dart';
import 'package:verengai/features/settings/providers/settings_providers.dart';
import 'package:verengai/features/statistics/providers/statistics_providers.dart';

import 'harness.dart';

void main() {
  final now = DateTime(2026, 3, 14, 9, 30);
  final documents = [sampleDocument(), sampleDocument(id: 2), sampleDocument(id: 3)];
  final folders = [
    Folder(id: 1, name: 'Inbox', isSystem: true, createdAt: now),
    Folder(
      id: 2,
      name: 'HIT 700 - Research Methods and Academic Writing',
      isSystem: false,
      createdAt: now,
    ),
  ];

  /// The data every library-ish screen pulls from, as values rather than from storage.
  Widget Function(Widget) libraryScope({LibraryView view = LibraryView.list}) =>
      (child) => ProviderScope(
            overrides: [
              libraryViewPreferenceProvider.overrideWith((ref) => Stream.value(view)),
              librarySortPreferenceProvider
                  .overrideWith((ref) => Stream.value(LibrarySort.recentlyOpened)),
              libraryDocumentsProvider
                  .overrideWith((ref, query) => Stream.value(documents)),
              childFoldersProvider.overrideWith((ref, parentId) => Stream.value(folders)),
              folderDocumentCountProvider.overrideWith((ref, id) => Stream.value(23)),
              folderProvider.overrideWith((ref, id) => Stream.value(folders.last)),
              folderPathProvider.overrideWith((ref, id) => Future.value(folders)),
              continueReadingProvider.overrideWith((ref) => Stream.value(documents)),
              recentDocumentsProvider.overrideWith((ref) => Stream.value(documents)),
              statsProvider.overrideWith(
                (ref, window) => Future.value(
                  const StatsSummary(
                    activeSeconds: 183 * 3600,
                    pagesRead: 12480,
                    documentsCompleted: 37,
                    streakDays: 128,
                  ),
                ),
              ),
            ],
            child: child,
          );

  group('home screen', () {
    testWidgets('fits a full library', (tester) async {
      await expectLaysOut(tester, HomeScreen.new, scope: libraryScope());
    });
  });

  group('library screen', () {
    testWidgets('fits as a list', (tester) async {
      await expectLaysOut(tester, LibraryScreen.new, scope: libraryScope());
    });

    testWidgets('fits as a grid', (tester) async {
      await expectLaysOut(
        tester,
        LibraryScreen.new,
        scope: libraryScope(view: LibraryView.grid),
      );
    });
  });

  group('folder screen', () {
    testWidgets('fits, with a long folder name in its breadcrumb', (tester) async {
      await expectLaysOut(
        tester,
        () => const FolderScreen(folderId: 2),
        scope: libraryScope(),
      );
    });
  });

  group('library search', () {
    testWidgets('fits its results', (tester) async {
      await expectLaysOut(tester, LibrarySearchScreen.new, scope: libraryScope());
    });
  });

  group('document details', () {
    testWidgets('fits its counts and metadata', (tester) async {
      await expectLaysOut(
        tester,
        () => const DocumentDetailsScreen(documentId: 1),
        scope: (child) => ProviderScope(
          overrides: [
            documentProvider.overrideWith((ref, id) => Stream.value(sampleDocument())),
            documentFolderProvider.overrideWith((ref, id) => Stream.value(folders.last)),
            bookmarkCountProvider.overrideWith((ref, id) => Stream.value(48)),
            noteCountProvider.overrideWith((ref, id) => Stream.value(123)),
            highlightCountProvider.overrideWith((ref, id) => Stream.value(406)),
            documentReadingSecondsProvider
                .overrideWith((ref, id) => Future.value(183 * 3600 + 47 * 60)),
          ],
          child: child,
        ),
      );
    });
  });

  group('storage gate', () {
    testWidgets('fits while it waits, when refused, and when granted', (tester) async {
      for (final granted in [null, false, true]) {
        await expectLaysOut(
          tester,
          () => const StorageGate(child: Scaffold(body: Center(child: Text('Library')))),
          scope: (child) => ProviderScope(
            overrides: [
              if (granted != null)
                storageAccessProvider.overrideWith((ref) => Future.value(granted)),
            ],
            child: child,
          ),
        );
      }
    });
  });

  group('reading status', () {
    testWidgets('fits in the corner and cancels its timer', (tester) async {
      // Rendered over a page, which is where it actually sits.
      await expectLaysOut(
        tester,
        () => const Scaffold(
          body: Stack(children: [Positioned.fill(child: ColoredBox(color: Colors.white)), ReadingStatus()]),
        ),
      );
    });
  });
}
