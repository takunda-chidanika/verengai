import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:verengai/domain/models/enums.dart';
import 'package:verengai/features/reader/widgets/reader_orientation.dart';

void main() {
  group('resolving', () {
    test('a document set to auto follows the app default', () {
      // This is what lets one preference turn the whole library landscape.
      expect(
        resolveOrientation(
          document: OrientationLock.auto,
          appDefault: OrientationLock.landscape,
        ),
        OrientationLock.landscape,
      );
    });

    test('a document with its own setting ignores the app default', () {
      expect(
        resolveOrientation(
          document: OrientationLock.portrait,
          appDefault: OrientationLock.landscape,
        ),
        OrientationLock.portrait,
      );
    });

    test('auto on both sides locks nothing', () {
      expect(
        resolveOrientation(
          document: OrientationLock.auto,
          appDefault: OrientationLock.auto,
        ),
        OrientationLock.auto,
      );
    });
  });

  group('what gets locked', () {
    test('auto allows every orientation', () {
      expect(orientationsFor(OrientationLock.auto), DeviceOrientation.values);
    });

    test('landscape allows both ways round', () {
      // Both, so the phone can be turned either way without the page flipping away.
      expect(orientationsFor(OrientationLock.landscape), [
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
    });

    test('portrait allows both ways round', () {
      expect(orientationsFor(OrientationLock.portrait), [
        DeviceOrientation.portraitUp,
        DeviceOrientation.portraitDown,
      ]);
    });
  });
}
