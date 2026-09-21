import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// A PDF handed over by another app, already copied somewhere we are allowed to read.
class IncomingShare {
  const IncomingShare({required this.path, required this.name});

  final String path;
  final String name;

  static IncomingShare? fromMap(Object? raw) {
    if (raw is! Map) return null;
    final path = raw['path'];
    final name = raw['name'];
    if (path is! String || path.isEmpty) return null;
    return IncomingShare(path: path, name: name is String ? name : 'Shared document.pdf');
  }
}

/// The Dart half of the share receiver in `MainActivity.kt`.
///
/// Only file paths cross this channel, never `content://` URIs - the read grant on an incoming URI
/// dies with the activity that received it, so the native side copies the bytes while the grant is
/// still good.
class ShareIntentChannel {
  const ShareIntentChannel();

  static const _methods = MethodChannel('zw.co.chidanika.verengai/share');
  static const _events = EventChannel('zw.co.chidanika.verengai/share_events');

  /// Whatever the app was launched with.
  ///
  /// Asked for once, after the router exists - calling it from `main` would mean arriving at a
  /// reader route before there is anything to navigate.
  Future<List<IncomingShare>> initialShares() async {
    try {
      final raw = await _methods.invokeListMethod<Object?>('getInitialShare');
      if (raw == null) return const [];
      return raw.map(IncomingShare.fromMap).nonNulls.toList(growable: false);
    } on MissingPluginException {
      // Host tests and any non-Android target: there is no share sheet to listen to.
      return const [];
    } on PlatformException catch (error) {
      debugPrint('Verengai: could not read the launch share: ${error.message}');
      return const [];
    }
  }

  /// Shares that arrive while the app is already running.
  Stream<IncomingShare> shares() => _events
      .receiveBroadcastStream()
      .map(IncomingShare.fromMap)
      .where((share) => share != null)
      .cast<IncomingShare>()
      .handleError((Object error) => debugPrint('Verengai: share stream error: $error'));
}
