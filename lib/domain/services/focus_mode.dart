import 'package:verengai/core/platform/dnd_channel.dart';
import 'package:verengai/data/repositories/preference_repository.dart';

/// Silences notifications while a document is open.
///
/// BRD §29 asks for a reading experience that is "completely distraction-free". Hiding the system
/// bars, which the reader already does, is not that: a message still slides a banner over the page.
/// Actually stopping it means moving Android's interruption filter, which the app is only allowed
/// to do once the user has granted Do Not Disturb access in system Settings.
///
/// Three rules govern this, all of them about not harming the user:
///
///  1. **Priority, never total silence.** [InterruptionFilter.priority] honours the user's own Do
///     Not Disturb rules, so alarms and starred contacts still get through. Setting
///     [InterruptionFilter.none] would mean a PDF reader could make someone sleep through their
///     alarm, which no reading feature is worth.
///  2. **It never outlives a reading session.** Restored when the reader closes and when the app
///     goes to the background, because a phone left silent by an app that is no longer in front of
///     you is a bug the user has no way to diagnose.
///  3. **A crash must not leave it on.** The previous filter is written to the database *before*
///     the change, and [recoverIfNeeded] puts it back at the next launch. Without this, a crash
///     mid-read would leave the phone silent with nothing on screen to explain why.
///
/// Access can be revoked at any moment without the app being told, so every operation re-checks and
/// treats refusal as ordinary.
class FocusMode {
  FocusMode({required this.preferences, this.channel = const DndChannel()});

  final PreferenceRepository preferences;
  final DndChannel channel;

  /// Whether this instance currently has the filter held down.
  bool _engaged = false;
  bool get isEngaged => _engaged;

  /// Silences notifications, if the user asked for it and Android allows it.
  ///
  /// Returns whether the filter was changed. A false here is not a failure to report - the user may
  /// simply not have turned the feature on.
  Future<bool> engage() async {
    if (_engaged) return true;
    if (!await preferences.silenceWhileReading()) return false;
    if (!await channel.hasAccess()) return false;

    final previous = await channel.currentFilter();
    if (previous == null) return false;

    // Already in some form of Do Not Disturb the user set themselves. Leave it alone: taking it
    // over would mean handing back the wrong state later.
    if (previous != InterruptionFilter.all) return false;

    // Recorded before the change, so a crash in the next millisecond is still recoverable.
    await preferences.rememberDndChange(previous);

    final changed = await channel.setFilter(InterruptionFilter.priority);
    if (!changed) {
      await preferences.clearDndChange();
      return false;
    }

    _engaged = true;
    return true;
  }

  /// Puts the interruption filter back where it was.
  ///
  /// Safe to call when nothing is engaged, which is what makes it safe to wire into every lifecycle
  /// path without tracking which one got there first.
  Future<void> release() async {
    if (!_engaged) return;
    _engaged = false;

    final previous = await preferences.pendingDndRestore() ?? InterruptionFilter.all;
    await channel.setFilter(previous);
    await preferences.clearDndChange();
  }

  /// Restores a filter left changed by a crash or a force-stop. Called once at startup.
  ///
  /// Returns whether anything had to be put back, which is worth knowing in a log: it means the app
  /// died while holding the user's phone silent.
  Future<bool> recoverIfNeeded() async {
    final previous = await preferences.pendingDndRestore();
    if (previous == null) return false;

    // The flag is cleared whether or not the filter could be restored. Leaving it set would mean
    // retrying forever on a device where access has since been revoked, and the user can always put
    // the filter back themselves.
    if (await channel.hasAccess()) {
      await channel.setFilter(previous);
    }
    await preferences.clearDndChange();
    return true;
  }
}
