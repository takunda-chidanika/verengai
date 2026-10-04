import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:verengai/core/theme/app_theme.dart';
import 'package:verengai/core/widgets/confirm_dialog.dart';
import 'package:verengai/domain/models/enums.dart';

/// The dialogs get their own file because they are opened from a route rather than rendered in
/// place, and because the prompt once outlived its own text controller - a crash worth a test
/// rather than a second screenshot.
void main() {
  /// Mounts an app and hands back a context to open a dialog from.
  Future<BuildContext> mount(WidgetTester tester, Size size, double textScale) async {
    addTearDown(tester.view.reset);
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;

    late BuildContext captured;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.of(ReaderThemeMode.light),
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
            child: Builder(
              builder: (context) {
                captured = context;
                return const Scaffold(body: SizedBox.shrink());
              },
            ),
          ),
        ),
      ),
    );
    return captured;
  }

  const sizes = <String, (Size, double)>{
    'small phone portrait': (Size(360, 640), 1.0),
    'small phone landscape': (Size(640, 360), 1.0),
    'small phone landscape, large text': (Size(640, 360), 1.5),
  };

  group('confirm dialog', () {
    for (final entry in sizes.entries) {
      testWidgets('fits at ${entry.key}', (tester) async {
        final (size, scale) = entry.value;
        final context = await mount(tester, size, scale);

        final answer = confirm(
          context,
          title: 'Delete this folder?',
          message: 'The folder and the documents inside it will be removed from your library. '
              'The files themselves stay in the Verengai folder on your phone.',
          confirmLabel: 'Delete',
          destructive: true,
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        expect(tester.takeException(), isNull, reason: 'the dialog overflowed at ${entry.key}');

        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        expect(await answer, isFalse);
      });
    }
  });

  group('text prompt', () {
    for (final entry in sizes.entries) {
      testWidgets('fits at ${entry.key}', (tester) async {
        final (size, scale) = entry.value;
        final context = await mount(tester, size, scale);

        final answer = promptForText(
          context,
          title: 'Rename this document',
          initialValue: 'Rethinking Institutional Capacity in Sub-Saharan Higher Education',
          label: 'Title',
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        expect(tester.takeException(), isNull, reason: 'the prompt overflowed at ${entry.key}');

        await tester.enterText(find.byType(TextField), '  A shorter title  ');
        await tester.tap(find.text('Save'));
        // Settling runs the exit animation, which is exactly when the controller used to be
        // disposed a frame too early.
        await tester.pumpAndSettle();

        expect(await answer, 'A shorter title', reason: 'the prompt should trim what it returns');
        expect(tester.takeException(), isNull, reason: 'the controller was used after disposal');
      });
    }

    testWidgets('returns nothing when left empty', (tester) async {
      final context = await mount(tester, const Size(360, 640), 1.0);

      final answer = promptForText(context, title: 'New folder', label: 'Name');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      await tester.enterText(find.byType(TextField), '   ');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(await answer, isNull, reason: 'whitespace is not a name');
    });
  });
}
