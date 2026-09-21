import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Android's Do Not Disturb interruption filters.
///
/// Only [priority] is ever set by this app. [none] would silence alarms too, which is not a
/// trade-off a reading app has any business making on the user's behalf.
abstract final class InterruptionFilter {
  /// Everything comes through: the normal state.
  static const all = 1;

  /// Do Not Disturb, honouring the user's own priority rules - alarms and starred contacts still
  /// get through.
  static const priority = 2;

  /// Total silence, including alarms. Never set by Verengai.
  static const none = 3;

  /// Alarms only.
  static const alarms = 4;
}

/// The Dart half of `DndChannel.kt`.
///
/// Every method degrades to a safe answer rather than throwing. Do Not Disturb access is a special
/// access the user can revoke in system Settings at any moment without telling the app, so "we are
/// not allowed to do that" is an ordinary outcome here, not an error.
class DndChannel {
  const DndChannel();

  static const _channel = MethodChannel('zw.co.chidanika.verengai/dnd');

  /// Whether the user has granted Do Not Disturb access.
  ///
  /// Re-checked on every use rather than cached, because it can be withdrawn mid-session.
  Future<bool> hasAccess() async {
    try {
      return await _channel.invokeMethod<bool>('hasAccess') ?? false;
    } on MissingPluginException {
      // Host tests and any non-Android target: there is no Do Not Disturb to ask about.
      return false;
    } on PlatformException catch (error) {
      debugPrint('Verengai: could not check Do Not Disturb access: ${error.message}');
      return false;
    }
  }

  /// Opens the system screen where the access is granted. Android offers no in-app prompt for it.
  Future<void> openAccessSettings() async {
    try {
      await _channel.invokeMethod<void>('openAccessSettings');
    } on MissingPluginException {
      // Nothing to open.
    } on PlatformException catch (error) {
      debugPrint('Verengai: could not open Do Not Disturb settings: ${error.message}');
    }
  }

  /// The filter currently in force, or null when it cannot be read.
  Future<int?> currentFilter() async {
    try {
      return await _channel.invokeMethod<int>('currentFilter');
    } on MissingPluginException {
      return null;
    } on PlatformException catch (error) {
      debugPrint('Verengai: could not read the interruption filter: ${error.message}');
      return null;
    }
  }

  /// Sets the filter, returning whether it actually changed.
  Future<bool> setFilter(int filter) async {
    try {
      return await _channel.invokeMethod<bool>('setFilter', {'filter': filter}) ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException catch (error) {
      debugPrint('Verengai: could not set the interruption filter: ${error.message}');
      return false;
    }
  }
}
