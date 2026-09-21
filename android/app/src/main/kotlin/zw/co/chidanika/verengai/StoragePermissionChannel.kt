package zw.co.chidanika.verengai

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.provider.Settings
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

/**
 * Tells Dart where shared storage is, and whether we are allowed to write to it.
 *
 * Verengai keeps its library in a folder called `Verengai` at the top of internal storage, so the
 * user can open it in any file manager and drop files into it. Android 11 onwards only allows a
 * top-level folder like that with All files access, which is a special access granted on a system
 * screen rather than a runtime permission dialog.
 *
 * Older versions (7 to 10) use the ordinary `WRITE_EXTERNAL_STORAGE` runtime permission instead,
 * which Flutter's own permission handling covers, so this class reports "granted" for them and lets
 * the write attempt be the real test.
 */
class StoragePermissionChannel(private val activity: Activity) {

    companion object {
        const val CHANNEL = "zw.co.chidanika.verengai/storage"
    }

    fun register(messenger: BinaryMessenger) {
        MethodChannel(messenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "hasAccess" -> result.success(hasAccess())

                "openAccessSettings" -> {
                    result.success(openAccessSettings())
                }

                // The real /storage/emulated/0, not the app-private directory that
                // path_provider's getExternalStorageDirectory returns.
                "externalRoot" -> result.success(
                    @Suppress("DEPRECATION")
                    Environment.getExternalStorageDirectory()?.absolutePath
                )

                else -> result.notImplemented()
            }
        }
    }

    private fun hasAccess(): Boolean = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
        Environment.isExternalStorageManager()
    } else {
        // Pre-11 there is no such thing as All files access; the legacy permission applies and a
        // failed write is the honest signal.
        true
    }

    /**
     * Opens the All files access screen for this app.
     *
     * Some builds do not carry the per-app screen, so a failure falls back to the full list rather
     * than leaving the user on a dead button.
     */
    private fun openAccessSettings(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) return false

        val perApp = Intent(
            Settings.ACTION_MANAGE_APP_ALL_FILES_ACCESS_PERMISSION,
            Uri.parse("package:${activity.packageName}"),
        )
        if (start(perApp)) return true
        return start(Intent(Settings.ACTION_MANAGE_ALL_FILES_ACCESS_PERMISSION))
    }

    private fun start(intent: Intent): Boolean = try {
        activity.startActivity(intent)
        true
    } catch (error: Exception) {
        false
    }
}
