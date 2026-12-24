import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:verengai/core/constants.dart';
import 'package:verengai/core/theme/app_colors.dart';
import 'package:verengai/data/db/app_database.dart';
import 'package:verengai/domain/models/enums.dart';
import 'package:verengai/domain/models/stats_summary.dart';
import 'package:verengai/features/document/presentation/bookmarks_screen.dart';
import 'package:verengai/features/document/presentation/highlights_screen.dart';
import 'package:verengai/features/document/presentation/notes_screen.dart';
import 'package:verengai/features/document/providers/document_providers.dart';
import 'package:verengai/features/library/providers/library_providers.dart';
import 'package:verengai/features/settings/presentation/about_screen.dart';
import 'package:verengai/features/statistics/presentation/history_screen.dart';
import 'package:verengai/features/statistics/presentation/statistics_screen.dart';
import 'package:verengai/features/statistics/providers/statistics_providers.dart';

import 'harness.dart';

/// The figures and strings here are chosen to be the widest a real reader would ever produce:
/// a four-figure page count, a thousand-page document, hours rather than minutes, and titles that
/// run to a full line. A short fixture passes layouts that a real library would break.
void main() {
  final now = DateTime(2026, 3, 14, 21, 38);

  group('statistics screen', () {
    testWidgets('fits its figures', (tester) async {
      await expectLaysOut(
        tester,
        StatisticsScreen.new,
        scope: (child) => ProviderScope(
          overrides: [
            statsProvider.overrideWith(
              (ref, window) => Future.value(
                const StatsSummary(
                  activeSeconds: 183 * 3600 + 47 * 60,
                  pagesRead: 12480,
                  documentsCompleted: 37,
                  streakDays: 128,
                ),
              ),
            ),
          ],
          child: child,
        ),
      );
    });

    testWidgets('fits with nothing read yet', (tester) async {
      await expectLaysOut(
        tester,
        StatisticsScreen.new,
        scope: (child) => ProviderScope(
          overrides: [
            statsProvider.overrideWith((ref, window) => Future.value(StatsSummary.empty)),
          ],
          child: child,
        ),
      );
    });
  });

  group('history screen', () {
    testWidgets('fits a list of sessions', (tester) async {
      await expectLaysOut(
        tester,
        HistoryScreen.new,
        scope: (child) => ProviderScope(
          overrides: [
            readingHistoryProvider.overrideWith(
              (ref) => Stream.value([
                for (var i = 0; i < 6; i++)
                  HistoryEntry(
                    documentId: i + 1,
                    title: 'Rethinking Institutional Capacity in Sub-Saharan Higher '
                        'Education: A Longitudinal Study (2009-2024)',
                    startedAt: now.subtract(Duration(days: i)),
                    activeSeconds: 7 * 3600 + 42 * 60,
                    endPage: 1337,
                  ),
              ]),
            ),
          ],
          child: child,
        ),
      );
    });

    testWidgets('fits with no history', (tester) async {
      await expectLaysOut(
        tester,
        HistoryScreen.new,
        scope: (child) => ProviderScope(
          overrides: [
            readingHistoryProvider.overrideWith((ref) => Stream.value(const [])),
          ],
          child: child,
        ),
      );
    });
  });

  group('annotation screens', () {
    const documentId = 1;

    testWidgets('bookmarks fit', (tester) async {
      await expectLaysOut(
        tester,
        () => const BookmarksScreen(documentId: documentId),
        scope: (child) => ProviderScope(
          overrides: [
            documentBookmarksProvider(documentId).overrideWith(
              (ref) => Stream.value([
                Bookmark(
                  id: 1,
                  documentId: documentId,
                  pageNumber: 1337,
                  title: 'The passage on absorptive capacity I keep coming back to',
                  createdAt: now,
                ),
                Bookmark(id: 2, documentId: documentId, pageNumber: 42, createdAt: now),
              ]),
            ),
          ],
          child: child,
        ),
      );
    });

    testWidgets('notes fit', (tester) async {
      await expectLaysOut(
        tester,
        () => const NotesScreen(documentId: documentId),
        scope: (child) => ProviderScope(
          overrides: [
            documentNotesProvider(documentId).overrideWith(
              (ref) => Stream.value([
                Note(
                  id: 1,
                  documentId: documentId,
                  pageNumber: 1337,
                  content: 'This is the argument the whole chapter turns on, and it contradicts '
                      'what was claimed on page 96 - worth raising with my supervisor before the '
                      'next draft goes in.',
                  createdAt: now,
                  updatedAt: now,
                ),
              ]),
            ),
          ],
          child: child,
        ),
      );
    });

    testWidgets('highlights fit', (tester) async {
      await expectLaysOut(
        tester,
        () => const HighlightsScreen(documentId: documentId),
        scope: (child) => ProviderScope(
          overrides: [
            documentHighlightsProvider(documentId).overrideWith(
              (ref) => Stream.value([
                for (final style in HighlightStyle.values)
                  Highlight(
                    id: style.index + 1,
                    documentId: documentId,
                    pageNumber: 1337,
                    startIndex: 0,
                    endIndex: 180,
                    selectedText: 'Institutional capacity, understood as the capability to '
                        'absorb and apply external knowledge, is not a stock but a flow, and it '
                        'decays without deliberate renewal.',
                    rects: const [],
                    colour: AppColors.highlightYellow.toARGB32(),
                    style: style,
                    createdAt: now,
                  ),
              ]),
            ),
          ],
          child: child,
        ),
      );
    });
  });

  group('about screen', () {
    testWidgets('fits', (tester) async {
      await expectLaysOut(tester, AboutScreen.new);
    });

    testWidgets('shows the version and opens the licences', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: AboutScreen()));
      expect(find.text('Version ${Verengai.version}'), findsOneWidget);

      final licences = find.text('Open-source licences');
      await tester.ensureVisible(licences);
      await tester.tap(licences);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(LicensePage), findsOneWidget);
    });
  });

  group('continue reading', () {
    testWidgets('a shelf of cards fits', (tester) async {
      await expectLaysOut(
        tester,
        () => Scaffold(
          body: Consumer(
            builder: (context, ref, _) {
              final documents = ref.watch(continueReadingProvider).value ?? const [];
              return ListView(
                children: [
                  for (final document in documents)
                    Text(document.title, maxLines: 2, overflow: TextOverflow.ellipsis),
                ],
              );
            },
          ),
        ),
        scope: (child) => ProviderScope(
          overrides: [
            continueReadingProvider.overrideWith(
              (ref) => Stream.value([sampleDocument(), sampleDocument(id: 2)]),
            ),
          ],
          child: child,
        ),
      );
    });
  });
}
