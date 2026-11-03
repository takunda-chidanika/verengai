import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:verengai/core/theme/app_colors.dart';
import 'package:verengai/core/widgets/empty_state.dart';
import 'package:verengai/core/widgets/pending_screen.dart';
import 'package:verengai/core/widgets/progress_ring.dart';
import 'package:verengai/domain/models/enums.dart';
import 'package:verengai/features/home/widgets/continue_reading_card.dart';
import 'package:verengai/features/library/widgets/document_grid_tile.dart';
import 'package:verengai/features/library/widgets/document_list_tile.dart';
import 'package:verengai/features/reader/widgets/page_indicator.dart';
import 'package:verengai/features/reader/widgets/reader_chrome.dart';
import 'package:verengai/features/reader/widgets/remove_highlight_sheet.dart';
import 'package:verengai/features/reader/widgets/selection_toolbar.dart';

import 'harness.dart';

void main() {
  group('selection toolbar', () {
    testWidgets('its three controls fit', (tester) async {
      await expectLaysOut(
        tester,
        () => Scaffold(
          body: SelectionToolbar(
            onHighlight: (_, _) {},
            onCopy: () {},
            onDismiss: () {},
          ),
        ),
      );
    });

    testWidgets('the palette fits once opened, and every colour can be reached', (tester) async {
      // Eight swatches, a divider and underline is the widest the bar ever gets. Mounted here
      // rather than through the harness, which unmounts when it is done measuring.
      addTearDown(tester.view.reset);
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;

      Color? chosen;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SelectionToolbar(
              onHighlight: (colour, _) => chosen = colour,
              onCopy: () {},
              onDismiss: () {},
            ),
          ),
        ),
      );

      await tester.longPress(find.byIcon(Icons.border_color_outlined));
      await tester.pump(const Duration(milliseconds: 350));

      expect(tester.takeException(), isNull, reason: 'the palette overflowed the bar');
      for (final name in ['Yellow', 'Green', 'Blue', 'Pink', 'Orange', 'Red', 'Purple', 'Teal']) {
        expect(find.byTooltip('Highlight in $name'), findsOneWidget, reason: '$name is missing');
      }

      // The last swatch starts off the edge of a narrow screen; it must scroll into reach.
      final teal = find.byTooltip('Highlight in Teal');
      await tester.scrollUntilVisible(teal, 40, scrollable: find.byType(Scrollable).last);
      await tester.tap(teal);
      expect(chosen, AppColors.highlightTeal);
      expect(find.byIcon(Icons.format_underlined), findsOneWidget,
          reason: 'underline should be reachable from the palette');
      expect(find.text('Copy'), findsNothing, reason: 'the palette replaces the usual controls');
    });

    // It sits over the text being selected, so it must stay a short strip at the bottom. A bare
    // VerticalDivider once stretched it most of the way up the screen without overflowing, which
    // the tests above could not see.
    for (final size in const [Size(360, 640), Size(640, 360)]) {
      testWidgets('stays short and at the bottom at ${size.width.toInt()}x${size.height.toInt()}',
          (tester) async {
        addTearDown(tester.view.reset);
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SelectionToolbar(
                onHighlight: (_, _) {},
                onCopy: () {},
                onDismiss: () {},
              ),
            ),
          ),
        );

        void expectShortAndLow(String state) {
          final bar = tester.getRect(
            find
                .descendant(of: find.byType(SelectionToolbar), matching: find.byType(Material))
                .first,
          );
          expect(bar.height, lessThan(64), reason: 'the $state bar grew tall');
          expect(size.height - bar.bottom, lessThan(24), reason: 'the $state bar left the bottom');
        }

        expectShortAndLow('usual');

        await tester.longPress(find.byIcon(Icons.border_color_outlined));
        await tester.pump(const Duration(milliseconds: 350));
        expectShortAndLow('palette');
      });
    }
  });

  group('remove highlight strip', () {
    testWidgets('a long passage stays two lines and both buttons fit', (tester) async {
      await expectLaysOut(
        tester,
        () => Scaffold(
          body: Align(
            alignment: Alignment.bottomCenter,
            child: RemoveHighlightStrip(
              text: 'A highlighted passage that runs on well past what two lines can hold. ' * 12,
              colour: Colors.yellow,
              onRemove: () {},
              onCancel: () {},
            ),
          ),
        ),
      );
    });

    testWidgets('clips the passage rather than showing all of it', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: RemoveHighlightStrip(
              text: 'word ' * 400,
              colour: Colors.yellow,
              onRemove: () {},
              onCancel: () {},
            ),
          ),
        ),
      );

      final text = tester.widget<Text>(find.textContaining('word'));
      expect(text.maxLines, 2);
      expect(find.text('Cancel'), findsOneWidget);
      expect(find.text('Remove highlight'), findsOneWidget);
    });
  });

  group('reader chrome', () {
    testWidgets('the top bar fits its five icons and a long title', (tester) async {
      await expectLaysOut(
        tester,
        () => ReaderChrome(
          visible: true,
          title: 'Rethinking Institutional Capacity in Sub-Saharan Higher Education',
          currentPage: 137,
          totalPages: 412,
          isBookmarked: true,
          hasNotesOnPage: true,
          onBack: () {},
          onToggleBookmark: () {},
          onSearch: () {},
          onContents: () {},
          onOverflow: () {},
          onPageSelected: (_) {},
        ),
      );
    });
  });

  group('page indicator', () {
    testWidgets('fits a four-digit page count', (tester) async {
      await expectLaysOut(
        tester,
        () => Scaffold(
          body: Center(
            child: PageIndicator(currentPage: 1337, totalPages: 2048, hasNotes: true),
          ),
        ),
      );
    });
  });

  group('document tiles', () {
    testWidgets('the list tile fits a long title', (tester) async {
      await expectLaysOut(
        tester,
        () => Scaffold(
          body: ListView(
            children: [
              DocumentListTile(document: sampleDocument(), onTap: () {}),
              DocumentListTile(
                document: sampleDocument(id: 2, status: DocumentStatus.completed),
                onTap: () {},
              ),
              DocumentListTile(
                document: sampleDocument(
                  id: 3,
                  isFavourite: true,
                  missingSince: DateTime(2026, 2, 1),
                ),
                onTap: () {},
              ),
            ],
          ),
        ),
      );
    });

    testWidgets('the grid tile fits at two columns', (tester) async {
      await expectLaysOut(
        tester,
        () => Scaffold(
          body: GridView.count(
            crossAxisCount: 2,
            childAspectRatio: 0.7,
            children: [
              for (var i = 1; i <= 4; i++)
                DocumentGridTile(document: sampleDocument(id: i), onTap: () {}),
            ],
          ),
        ),
      );
    });
  });

  group('continue reading card', () {
    testWidgets('fits a long title and its progress', (tester) async {
      await expectLaysOut(
        tester,
        () => Scaffold(
          body: ContinueReadingCard(document: sampleDocument(), onTap: () {}),
        ),
      );
    });
  });

  group('shared widgets', () {
    testWidgets('empty state fits, with and without the logo', (tester) async {
      await expectLaysOut(
        tester,
        () => Scaffold(
          body: EmptyState(
            icon: Icons.folder_outlined,
            title: 'Nothing in this folder yet',
            message: 'Add a PDF to the Verengai folder on your phone and it will appear here, '
                'or import one from another app.',
            action: FilledButton(onPressed: () {}, child: const Text('Import a document')),
          ),
        ),
      );
    });

    testWidgets('empty state with the logo fits', (tester) async {
      await expectLaysOut(
        tester,
        () => const Scaffold(
          body: EmptyState(
            showLogo: true,
            title: 'Your library is empty',
            message: 'Documents you add will be organised into folders you choose.',
          ),
        ),
      );
    });

    testWidgets('pending screen fits', (tester) async {
      await expectLaysOut(
        tester,
        () => const PendingScreen(
          title: 'Weekly highlights',
          note: 'This is on the way. Your reading is already being recorded, so the figures will '
              'be there when it arrives.',
        ),
      );
    });

    testWidgets('progress ring fits at its label sizes', (tester) async {
      await expectLaysOut(
        tester,
        () => const Scaffold(
          body: Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                ProgressRing(progress: 0.0),
                ProgressRing(progress: 0.37),
                ProgressRing(progress: 1.0),
                ProgressRing(progress: 0.5, size: 64),
              ],
            ),
          ),
        ),
      );
    });
  });
}
