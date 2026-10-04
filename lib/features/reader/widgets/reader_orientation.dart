import 'package:flutter/services.dart';
import 'package:verengai/domain/models/enums.dart';

/// Works out which way the reader should sit.
///
/// A document's own setting wins. [OrientationLock.auto] on a document means "whatever the app is
/// set to", which is how one preference can turn the whole library landscape while still letting a
/// single document be pinned the other way.
///
/// If the app default is itself auto, nothing is locked and the device decides.
OrientationLock resolveOrientation({
  required OrientationLock document,
  required OrientationLock appDefault,
}) =>
    document == OrientationLock.auto ? appDefault : document;

/// The orientations to allow for a given lock.
List<DeviceOrientation> orientationsFor(OrientationLock lock) => switch (lock) {
      OrientationLock.auto => DeviceOrientation.values,
      OrientationLock.portrait => const [
          DeviceOrientation.portraitUp,
          DeviceOrientation.portraitDown,
        ],
      OrientationLock.landscape => const [
          DeviceOrientation.landscapeLeft,
          DeviceOrientation.landscapeRight,
        ],
    };
