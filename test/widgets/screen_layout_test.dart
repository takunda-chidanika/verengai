import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:verengai/data/db/app_database.dart';
import 'package:verengai/domain/models/enums.dart';
import 'package:verengai/features/document/providers/document_providers.dart';
import 'package:verengai/features/library/providers/folder_providers.dart';
import 'package:verengai/features/library/widgets/document_actions_sheet.dart';
import 'package:verengai/features/library/widgets/move_to_folder_sheet.dart';
import 'package:verengai/features/reader/providers/reader_providers.dart';
import 'package:verengai/features/reader/widgets/contents_sheet.dart';
import 'package:verengai/features/reader/widgets/reader_settings_sheet.dart';
import 'package:verengai/features/settings/presentation/settings_screen.dart';
import 'package:verengai/features/settings/providers/settings_providers.dart';

import 'harness.dart';
import 'outline_fixture.dart';

/// Everything here is overridden with a value rather than read from a database.
///
/// `testWidgets` drives a fake clock, so awaiting real database work inside one can deadlock - and
/// a layout test has no business touching storage anyway. The values below are deliberately
/// awkward: long titles, four-digit pages, a large storage figure.
void main() {
  const documentId = 1;
  final now = DateTime(2026, 3, 14, 9, 30);

  group('settings screen', () {
    testWidgets('fits, including the orientation control', (tester) async {
      // Three segments each carrying an icon and a word - Landscape, Portrait, Auto - make the
      // widest row on the screen, and SegmentedButton does not scroll.
      await expectLaysOut(
        tester,
        SettingsScreen.new,
        scope: (child) => ProviderScope(
          overrides: [
            appThemeModeProvider.overrideWith((ref) => Stream.value(AppThemeMode.system)),
            keepScreenOnPreferenceProvider.overrideWith((ref) => Stream.value(true)),
            defaultOrientationProvider
                .overrideWith((ref) => Stream.value(OrientationLock.landscape)),
            storageUsedBytesProvider.overrideWith((ref) => Future.value(3_221_225_472)),
            silenceWhileReadingProvider.overrideWith((ref) => Stream.value(true)),
            dndAccessProvider.overrideWith((ref) => Future.value(false)),
          ],
          child: child,
        ),
      );
    });

    testWidgets('fits the night strength slider under the theme list', (tester) async {
      await expectLaysOut(
        tester,
        SettingsScreen.new,
        scope: (child) => ProviderScope(
          overrides: [
            appThemeModeProvider.overrideWith((ref) => Stream.value(AppThemeMode.night)),
            nightStrengthProvider.overrideWith((ref) => Stream.value(0.8)),
            keepScreenOnPreferenceProvider.overrideWith((ref) => Stream.value(true)),
            defaultOrientationProvider
                .overrideWith((ref) => Stream.value(OrientationLock.landscape)),
            storageUsedBytesProvider.overrideWith((ref) => Future.value(3_221_225_472)),
            silenceWhileReadingProvider.overrideWith((ref) => Stream.value(true)),
            dndAccessProvider.overrideWith((ref) => Future.value(false)),
          ],
          child: child,
        ),
      );
    });
  });

  group('reader settings sheet', () {
    testWidgets('fits its theme, mode and orientation controls', (tester) async {
      await expectLaysOut(
        tester,
        () => const Scaffold(body: ReaderSettingsSheet(documentId: documentId)),
        scope: (child) => ProviderScope(
          overrides: [
            readerSettingsProvider(documentId).overrideWith(
              (ref) => Stream.value(
                DocumentSetting(
                  documentId: documentId,
                  zoomRelative: 1.0,
                  pageOffsetX: 0,
                  pageOffsetY: 0,
                  pageMode: PageMode.continuous,
                  readingDirection: ReadingDirection.vertical,
                  theme: ReaderThemeMode.sepia,
                  invertPages: true,
                  brightness: 0.6,
                  orientation: OrientationLock.auto,
                  updatedAt: now,
                ),
              ),
            ),
          ],
          child: child,
        ),
      );
    });

    // Five theme chips and the strength slider are the most the sheet ever shows at once.
    testWidgets('fits five theme choices and the night strength slider', (tester) async {
      await expectLaysOut(
        tester,
        () => const Scaffold(body: ReaderSettingsSheet(documentId: documentId)),
        scope: (child) => ProviderScope(
          overrides: [
            nightStrengthProvider.overrideWith((ref) => Stream.value(0.3)),
            readerSettingsProvider(documentId).overrideWith(
              (ref) => Stream.value(
                DocumentSetting(
                  documentId: documentId,
                  zoomRelative: 1.0,
                  pageOffsetX: 0,
                  pageOffsetY: 0,
                  pageMode: PageMode.continuous,
                  readingDirection: ReadingDirection.vertical,
                  theme: ReaderThemeMode.night,
                  invertPages: true,
                  brightness: 0.6,
                  orientation: OrientationLock.auto,
                  updatedAt: now,
                ),
              ),
            ),
          ],
          child: child,
        ),
      );
    });

    testWidgets('offers night strength only when the page is in night', (tester) async {
      Future<void> pumpWith(ReaderThemeMode theme) => tester.pumpWidget(
            ProviderScope(
              overrides: [
                nightStrengthProvider.overrideWith((ref) => Stream.value(0.5)),
                readerSettingsProvider(documentId).overrideWith(
                  (ref) => Stream.value(
                    DocumentSetting(
                      documentId: documentId,
                      zoomRelative: 1.0,
                      pageOffsetX: 0,
                      pageOffsetY: 0,
                      pageMode: PageMode.continuous,
                      readingDirection: ReadingDirection.vertical,
                      theme: theme,
                      invertPages: true,
                      orientation: OrientationLock.auto,
                      updatedAt: now,
                    ),
                  ),
                ),
              ],
              child: const MaterialApp(
                home: Scaffold(body: ReaderSettingsSheet(documentId: documentId)),
              ),
            ),
          );

      await pumpWith(ReaderThemeMode.night);
      await tester.pump();
      expect(find.text('Night strength'), findsOneWidget);
      expect(find.widgetWithText(ChoiceChip, 'Night'), findsOneWidget);

      // A ProviderScope keeps the overrides it was first built with, so start a fresh one.
      await tester.pumpWidget(const SizedBox());
      await pumpWith(ReaderThemeMode.sepia);
      await tester.pump();
      expect(find.text('Night strength'), findsNothing);

      // Unmount, so the auto-disposing providers' timers run out before the test ends.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 1));
    });
  });

  group('contents sheet', () {
    Widget Function(Widget) scopeWith(List<Bookmark> bookmarks) => (child) => ProviderScope(
          overrides: [
            documentBookmarksProvider(documentId)
                .overrideWith((ref) => Stream.value(bookmarks)),
          ],
          child: child,
        );

    testWidgets('fits a deep outline', (tester) async {
      await expectLaysOut(
        tester,
        () => Scaffold(
          body: ContentsSheet(
            documentId: documentId,
            outline: deepOutline,
            currentPage: 35,
            onGoToDest: (_) {},
            onGoToPage: (_) {},
          ),
        ),
        scope: scopeWith([
          Bookmark(
            id: 1,
            documentId: documentId,
            pageNumber: 1337,
            title: 'The passage on absorptive capacity I keep coming back to',
            createdAt: now,
          ),
          Bookmark(id: 2, documentId: documentId, pageNumber: 42, createdAt: now),
        ]),
      );
    });

    testWidgets('fits while still loading', (tester) async {
      await expectLaysOut(
        tester,
        () => Scaffold(
          body: ContentsSheet(
            documentId: documentId,
            outline: null,
            currentPage: 1,
            onGoToDest: (_) {},
            onGoToPage: (_) {},
          ),
        ),
        scope: scopeWith(const []),
      );
    });

    testWidgets('fits the no-outline empty state', (tester) async {
      // The common case: a scanned paper with no table of contents at all.
      await expectLaysOut(
        tester,
        () => Scaffold(
          body: ContentsSheet(
            documentId: documentId,
            outline: const [],
            currentPage: 1,
            onGoToDest: (_) {},
            onGoToPage: (_) {},
          ),
        ),
        scope: scopeWith(const []),
      );
    });
  });

  group('library sheets', () {
    testWidgets('document actions fits', (tester) async {
      await expectLaysOut(
        tester,
        () => Scaffold(body: DocumentActionsSheet(document: sampleDocument())),
        scope: (child) => ProviderScope(child: child),
      );
    });

    testWidgets('move to folder fits', (tester) async {
      await expectLaysOut(
        tester,
        () => Scaffold(body: MoveToFolderSheet(onSelected: (_) {})),
        scope: (child) => ProviderScope(
          overrides: [
            allFoldersProvider.overrideWith(
              (ref) => Stream.value([
                Folder(id: 1, name: 'Inbox', isSystem: true, createdAt: now),
                Folder(
                  id: 2,
                  name: 'HIT 700 - Research Methods and Academic Writing',
                  isSystem: false,
                  createdAt: now,
                ),
                Folder(id: 3, name: 'Semester 2', isSystem: false, parentId: 2, createdAt: now),
              ]),
            ),
          ],
          child: child,
        ),
      );
    });
  });
}
