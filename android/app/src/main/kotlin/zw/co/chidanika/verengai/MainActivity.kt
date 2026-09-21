package zw.co.chidanika.verengai

import android.content.Intent
import android.net.Uri
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.provider.OpenableColumns
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.UUID
import java.util.concurrent.Executors

/**
 * Receives PDFs shared or opened from other apps.
 *
 * This is written by hand rather than taken from a package. The available plugins wrap the same
 * three Android calls used below, and the most popular one has an unresolved bug on exactly the case
 * that matters most here - "Open with" on a `content://` PDF from Gmail or WhatsApp.
 *
 * The central problem is that the read grant on an incoming `content://` URI lasts only as long as
 * this activity. Handing the URI to Dart and reading it later fails, sometimes immediately and
 * sometimes a second later, which is worse. So the bytes are copied into the app's cache here, while
 * the grant is definitely alive, and only the resulting file path crosses the channel.
 *
 * Two delivery paths, because a share can arrive either way:
 *  - **Cold start:** the intent is already on the activity when Dart comes up, so Dart asks for it
 *    once via [METHOD_CHANNEL] after its router is ready.
 *  - **Already running:** `onNewIntent` fires, and the share is pushed down [EVENT_CHANNEL]. If Dart
 *    is not listening yet it is held until it asks.
 */
class MainActivity : FlutterActivity() {

    private companion object {
        const val METHOD_CHANNEL = "zw.co.chidanika.verengai/share"
        const val EVENT_CHANNEL = "zw.co.chidanika.verengai/share_events"
        const val INCOMING_DIR = "incoming"
    }

    private val tree = DocumentTreeChannel(this)
    private val worker = Executors.newSingleThreadExecutor()
    private val main = Handler(Looper.getMainLooper())

    private var events: EventChannel.EventSink? = null
    private var stashed: MutableList<Map<String, String>> = mutableListOf()

    /** The launch intent is only ever consumed once, however many times Dart asks. */
    private var launchIntentConsumed = false

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        DndChannel(this).register(flutterEngine.dartExecutor.binaryMessenger)
        tree.register(flutterEngine.dartExecutor.binaryMessenger)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, METHOD_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getInitialShare" -> {
                        val pending = ArrayList(stashed)
                        stashed.clear()
                        if (launchIntentConsumed) {
                            result.success(pending)
                        } else {
                            launchIntentConsumed = true
                            copyFrom(intent) { copied ->
                                result.success(pending + copied)
                            }
                        }
                    }
                    else -> result.notImplemented()
                }
            }

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, EVENT_CHANNEL)
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, sink: EventChannel.EventSink?) {
                    events = sink
                    // Anything that arrived before Dart was listening goes out now.
                    stashed.forEach { sink?.success(it) }
                    stashed.clear()
                }

                override fun onCancel(arguments: Any?) {
                    events = null
                }
            })
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        clearStaleCache()
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        copyFrom(intent) { copied ->
            val sink = events
            if (sink != null) {
                copied.forEach { sink.success(it) }
            } else {
                stashed.addAll(copied)
            }
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        // super first: the Flutter delegate forwards results to plugins, and skipping it breaks
        // every plugin that starts an activity.
        super.onActivityResult(requestCode, resultCode, data)
        tree.onActivityResult(requestCode, resultCode, data)
    }

    override fun onDestroy() {
        tree.closeAllHandles()
        worker.shutdown()
        super.onDestroy()
    }

    /**
     * Copies whatever PDFs [intent] refers to into the cache, off the main thread, then reports the
     * results back on it.
     */
    private fun copyFrom(intent: Intent?, onDone: (List<Map<String, String>>) -> Unit) {
        val uris = urisFrom(intent)
        if (uris.isEmpty()) {
            onDone(emptyList())
            return
        }
        worker.execute {
            val copied = uris.mapNotNull { copyToCache(it) }
            main.post { onDone(copied) }
        }
    }

    private fun urisFrom(intent: Intent?): List<Uri> {
        if (intent == null) return emptyList()
        return when (intent.action) {
            Intent.ACTION_VIEW -> listOfNotNull(intent.data)
            Intent.ACTION_SEND -> listOfNotNull(
                @Suppress("DEPRECATION")
                intent.getParcelableExtra(Intent.EXTRA_STREAM) as? Uri
            )
            Intent.ACTION_SEND_MULTIPLE -> @Suppress("DEPRECATION")
            (intent.getParcelableArrayListExtra<Uri>(Intent.EXTRA_STREAM) ?: emptyList())
            else -> emptyList()
        }
    }

    /** Returns the cached path and the file's display name, or null if it could not be read. */
    private fun copyToCache(uri: Uri): Map<String, String>? = try {
        val name = displayNameOf(uri)
        val dir = File(cacheDir, INCOMING_DIR).apply { mkdirs() }
        // A UUID rather than the display name: two apps can share files with the same name, and a
        // display name from another app is not safe to use as a path.
        val target = File(dir, "${UUID.randomUUID()}.pdf")

        contentResolver.openInputStream(uri)?.use { input ->
            target.outputStream().use { output -> input.copyTo(output) }
        } ?: throw IllegalStateException("no stream for $uri")

        mapOf("path" to target.absolutePath, "name" to name)
    } catch (error: Exception) {
        null
    }

    private fun displayNameOf(uri: Uri): String {
        if (uri.scheme == "file") {
            return uri.lastPathSegment ?: "Shared document.pdf"
        }
        contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)
            ?.use { cursor ->
                val column = cursor.getColumnIndex(OpenableColumns.DISPLAY_NAME)
                if (column >= 0 && cursor.moveToFirst()) {
                    cursor.getString(column)?.let { return it }
                }
            }
        return uri.lastPathSegment ?: "Shared document.pdf"
    }

    /**
     * Empties the staging directory at launch.
     *
     * Imports copy these files into app storage and the originals become dead weight. Clearing on
     * launch rather than after each import also cleans up anything left behind by a crash.
     */
    private fun clearStaleCache() {
        worker.execute {
            runCatching { File(cacheDir, INCOMING_DIR).deleteRecursively() }
        }
    }
}
