import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// The Dart half of `StoragePermissionChannel.kt`.
///
/// Verengai keeps its library in a folder called `Verengai` at the top of internal storage so it can
/// be opened in any file manager. Android 11 onwards only allows a top-level folder like that with
/// All files access, which is granted on a system screen rather than through a permission dialog.
///
/// Every call degrades to a safe answer rather than throwing: the access can be withdrawn at any
/// moment without the app being told, so being refused is an ordinary outcome here.
class StorageChannel {
  const StorageChannel();

  static const _channel = MethodChannel('zw.co.chidanika.verengai/storage');

  /// Whether the app may write to shared storage.
  ///
  /// Re-checked rather than cached, because it can be revoked while the app is running.
  Future<bool> hasAccess() async {
    try {
      return await _channel.invokeMethod<bool>('hasAccess') ?? false;
    } on MissingPluginException {
      // Host tests and any non-Android target.
      return false;
    } on PlatformException catch (error) {
      debugPrint('Verengai: could not check storage access: ${error.message}');
      return false;
    }
  }

  /// Opens the All files access screen. Android offers no in-app prompt for it.
  Future<void> openAccessSettings() async {
    try {
      await _channel.invokeMethod<bool>('openAccessSettings');
    } on MissingPluginException {
      // Nothing to open.
    } on PlatformException catch (error) {
      debugPrint('Verengai: could not open storage settings: ${error.message}');
    }
  }

  /// The real shared storage root, typically `/storage/emulated/0`.
  ///
  /// Deliberately not `path_provider`'s `getExternalStorageDirectory`, which returns the
  /// app-private directory buried under `Android/data` - invisible to file managers on Android 11+
  /// and deleted when the app is uninstalled.
  Future<String?> externalRoot() async {
    try {
      return await _channel.invokeMethod<String>('externalRoot');
    } on MissingPluginException {
      return null;
    } on PlatformException catch (error) {
      debugPrint('Verengai: could not resolve shared storage: ${error.message}');
      return null;
    }
  }
}
