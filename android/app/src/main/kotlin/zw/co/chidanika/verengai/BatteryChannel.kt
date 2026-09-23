package zw.co.chidanika.verengai

import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.os.BatteryManager
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

/**
 * Reports the battery level for the readout in the reader.
 *
 * The reader hides the system bars so the page gets the whole screen, which also takes away the
 * clock and the battery indicator. This hands the battery back.
 *
 * `ACTION_BATTERY_CHANGED` is a sticky broadcast, so passing a null receiver returns the last value
 * the system published rather than subscribing to anything. There is no receiver to register,
 * unregister or leak, and the reader asks once a minute - a level that moves a percent every few
 * minutes does not need a stream.
 */
class BatteryChannel(private val context: Context) {

    companion object {
        const val CHANNEL = "zw.co.chidanika.verengai/battery"
    }

    fun register(messenger: BinaryMessenger) {
        MethodChannel(messenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "level" -> result.success(read())
                else -> result.notImplemented()
            }
        }
    }

    /** Percent and whether it is charging, or null when the system will not say. */
    private fun read(): Map<String, Any?>? {
        val status = context.registerReceiver(
            null,
            IntentFilter(Intent.ACTION_BATTERY_CHANGED),
        ) ?: return null

        val level = status.getIntExtra(BatteryManager.EXTRA_LEVEL, -1)
        val scale = status.getIntExtra(BatteryManager.EXTRA_SCALE, -1)
        if (level < 0 || scale <= 0) return null

        val state = status.getIntExtra(BatteryManager.EXTRA_STATUS, -1)
        return mapOf(
            "percent" to (level * 100 / scale),
            "charging" to (state == BatteryManager.BATTERY_STATUS_CHARGING ||
                state == BatteryManager.BATTERY_STATUS_FULL),
        )
    }
}
