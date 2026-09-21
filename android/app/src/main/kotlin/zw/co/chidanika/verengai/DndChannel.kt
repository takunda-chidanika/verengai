package zw.co.chidanika.verengai

import android.app.Activity
import android.app.NotificationManager
import android.content.Context
import android.content.Intent
import android.provider.Settings
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

/**
 * Lets the reader silence notifications while a document is open.
 *
 * Android gives an app no way to suppress *other* apps' notifications by asking politely. The only
 * route is Do Not Disturb policy access, a special access the user grants once in system Settings -
 * so everything here is written to work correctly when that access has never been granted, or has
 * been revoked since, which the user can do at any moment without telling the app.
 *
 * This class only moves the filter. Deciding whether to, remembering what it was, and putting it
 * back are all Dart's job in `FocusMode`, because those decisions need the user's preference and
 * survive process death.
 */
class DndChannel(private val activity: Activity) {

    companion object {
        const val CHANNEL = "zw.co.chidanika.verengai/dnd"
    }

    private val notifications: NotificationManager
        get() = activity.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

    fun register(messenger: BinaryMessenger) {
        MethodChannel(messenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "hasAccess" -> result.success(hasAccess())

                "openAccessSettings" -> {
                    activity.startActivity(
                        Intent(Settings.ACTION_NOTIFICATION_POLICY_ACCESS_SETTINGS)
                    )
                    result.success(null)
                }

                // Null rather than an error when access is missing: not being allowed to read the
                // filter is an ordinary state, not a failure worth throwing over.
                "currentFilter" -> result.success(
                    if (hasAccess()) notifications.currentInterruptionFilter else null
                )

                "setFilter" -> {
                    val filter = call.argument<Int>("filter")
                    if (filter == null) {
                        result.error("bad_argument", "filter is required", null)
                    } else {
                        result.success(setFilter(filter))
                    }
                }

                else -> result.notImplemented()
            }
        }
    }

    private fun hasAccess(): Boolean = try {
        notifications.isNotificationPolicyAccessGranted
    } catch (error: Exception) {
        false
    }

    /** Returns whether the filter was actually changed. */
    private fun setFilter(filter: Int): Boolean {
        if (!hasAccess()) return false
        return try {
            notifications.setInterruptionFilter(filter)
            true
        } catch (error: SecurityException) {
            // Access can be revoked between the check above and this call.
            false
        }
    }
}
