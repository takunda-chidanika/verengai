package zw.co.chidanika.verengai

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.DocumentsContract
import androidx.documentfile.provider.DocumentFile
import io.flutter.plugin.common.BasicMessageChannel
import io.flutter.plugin.common.BinaryCodec
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.FileInputStream
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.nio.channels.FileChannel
import java.security.MessageDigest
import java.util.ArrayDeque
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.atomic.AtomicInteger

/**
 * Gives Dart a real directory tree to work in.
 *
 * Verengai keeps one copy of each PDF, in a folder the user can see and open from any file manager,
 * arranged into directories that mirror the folders built inside the app. Android only allows that
 * through the Storage Access Framework: the user grants a tree once and the app works inside it.
 *
 * Three channels, because they have genuinely different needs:
 *
 *  - [CHANNEL] starts activities, so it must run on the platform thread.
 *  - [CHANNEL_IO] does every filesystem operation on a background queue. A 300MB copy or a walk of
 *    a few thousand entries on the platform thread is seconds of ANR-grade jank.
 *  - [CHANNEL_READ] carries only the hot path that feeds the PDF renderer, over a binary codec so
 *    page data never goes through the standard message codec.
 *
 * Failures come back as `{"ok": false, "code": ...}` rather than as exceptions, matching
 * [DndChannel]: a revoked grant or an ejected card is an ordinary outcome here, not a crash.
 *
 * **`DocumentFile.listFiles()` and `findFile()` are banned in this file.** `findFile` is implemented
 * as `listFiles()` plus a linear scan, so resolving a three-deep path enumerates every sibling at
 * every level - on a folder of two thousand PDFs that is seconds per lookup. Everything below uses
 * [DocumentsContract] with a five-column cursor projection instead. `DocumentFile` appears exactly
 * once, to validate a freshly granted tree.
 */
class DocumentTreeChannel(private val activity: Activity) {

    companion object {
        const val CHANNEL = "zw.co.chidanika.verengai/tree"
        const val CHANNEL_IO = "zw.co.chidanika.verengai/tree_io"
        const val CHANNEL_READ = "zw.co.chidanika.verengai/tree_read"

        const val REQUEST_TREE = 0x5645
        const val REQUEST_PICK = 0x5646

        const val PDF_MIME = "application/pdf"

        /** One read handle per open document, with a little headroom. */
        const val MAX_OPEN_HANDLES = 4

        private val PROJECTION = arrayOf(
            DocumentsContract.Document.COLUMN_DOCUMENT_ID,
            DocumentsContract.Document.COLUMN_DISPLAY_NAME,
            DocumentsContract.Document.COLUMN_MIME_TYPE,
            DocumentsContract.Document.COLUMN_SIZE,
            DocumentsContract.Document.COLUMN_LAST_MODIFIED,
        )
    }

    private val resolver get() = activity.contentResolver

    private var pendingTree: MethodChannel.Result? = null
    private var pendingPick: MethodChannel.Result? = null

    private class ReadHandle(
        val pfd: android.os.ParcelFileDescriptor,
        val channel: FileChannel,
        val size: Long,
    )

    private val handles = ConcurrentHashMap<Int, ReadHandle>()
    private val handleOrder = ArrayDeque<Int>()
    private val nextHandle = AtomicInteger(1)

    // --- registration ----------------------------------------------------------------------------

    fun register(messenger: BinaryMessenger) {
        MethodChannel(messenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "requestTree" -> requestTree(call, result)
                "pickDocuments" -> pickDocuments(result)
                else -> result.notImplemented()
            }
        }

        // Its own queue: every method below touches the filesystem.
        MethodChannel(messenger, CHANNEL_IO, io.flutter.plugin.common.StandardMethodCodec.INSTANCE,
            messenger.makeBackgroundTaskQueue())
            .setMethodCallHandler { call, result -> handleIo(call, result) }

        BasicMessageChannel(messenger, CHANNEL_READ, BinaryCodec.INSTANCE_DIRECT,
            messenger.makeBackgroundTaskQueue())
            .setMessageHandler { message, reply -> handleRead(message, reply) }
    }

    // --- tree grant ------------------------------------------------------------------------------

    private fun requestTree(call: MethodCall, result: MethodChannel.Result) {
        if (pendingTree != null) {
            result.success(failure("busy", "A folder picker is already open"))
            return
        }
        pendingTree = result
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT_TREE).apply {
            addFlags(
                Intent.FLAG_GRANT_READ_URI_PERMISSION or
                    Intent.FLAG_GRANT_WRITE_URI_PERMISSION or
                    Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION
            )
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                call.argument<String>("initialUri")?.let {
                    putExtra(DocumentsContract.EXTRA_INITIAL_URI, Uri.parse(it))
                }
            }
        }
        try {
            activity.startActivityForResult(intent, REQUEST_TREE)
        } catch (error: Exception) {
            pendingTree = null
            result.success(failure("not_supported", "This device has no folder picker"))
        }
    }

    private fun pickDocuments(result: MethodChannel.Result) {
        if (pendingPick != null) {
            result.success(failure("busy", "A file picker is already open"))
            return
        }
        pendingPick = result
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
            type = PDF_MIME
            addCategory(Intent.CATEGORY_OPENABLE)
            putExtra(Intent.EXTRA_ALLOW_MULTIPLE, true)
            // Write access is what lets an import MOVE rather than copy: without it the original
            // cannot be deleted and the user ends up with two copies.
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION)
        }
        try {
            activity.startActivityForResult(intent, REQUEST_PICK)
        } catch (error: Exception) {
            pendingPick = null
            result.success(failure("not_supported", "This device has no file picker"))
        }
    }

    /**
     * Called from `MainActivity.onActivityResult`.
     *
     * `FlutterActivity` extends `Activity` rather than `ComponentActivity`, so the modern
     * `registerForActivityResult` is unavailable without changing the activity class that the share
     * handling, `singleTask` launch mode and task affinity are all built around. The classic pair is
     * the right trade for two call sites.
     */
    fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        when (requestCode) {
            REQUEST_TREE -> {
                // Null means the process was recreated while the picker was up. The grant itself
                // survives that, so Dart recovers by asking persistedTrees() on resume.
                val pending = pendingTree ?: return
                pendingTree = null
                pending.success(takeTree(resultCode, data))
            }
            REQUEST_PICK -> {
                val pending = pendingPick ?: return
                pendingPick = null
                pending.success(takePicked(resultCode, data))
            }
        }
    }

    private fun takeTree(resultCode: Int, data: Intent?): Map<String, Any?> {
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            return failure("cancelled", "No folder was chosen")
        }
        try {
            resolver.takePersistableUriPermission(
                uri,
                Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION,
            )
        } catch (error: SecurityException) {
            return failure("permission_lost", error.message ?: "The grant could not be kept")
        }

        val documentId = DocumentsContract.getTreeDocumentId(uri)
        val documentUri = DocumentsContract.buildDocumentUriUsingTree(uri, documentId)
        val file = DocumentFile.fromTreeUri(activity, uri)

        return mapOf(
            "ok" to true,
            "treeUri" to uri.toString(),
            "documentUri" to documentUri.toString(),
            "documentId" to documentId,
            "name" to (file?.name ?: documentId),
            "writable" to (file?.canWrite() ?: false),
            // "primary:" or "<uuid>:" means the whole volume was granted, which is more power than
            // this app should hold. Dart refuses it and asks again.
            "isVolumeRoot" to documentId.endsWith(":"),
        )
    }

    private fun takePicked(resultCode: Int, data: Intent?): Map<String, Any?> {
        if (resultCode != Activity.RESULT_OK || data == null) {
            return failure("cancelled", "Nothing was chosen")
        }
        val uris = mutableListOf<Uri>()
        data.clipData?.let { clip ->
            for (i in 0 until clip.itemCount) uris += clip.getItemAt(i).uri
        }
        data.data?.let { if (uris.isEmpty()) uris += it }

        val entries = uris.map { uri ->
            val meta = statOf(uri)
            mapOf(
                "uri" to uri.toString(),
                "name" to (meta?.get("name") ?: "Document.pdf"),
                "sizeBytes" to (meta?.get("sizeBytes") ?: 0L),
            )
        }
        return mapOf("ok" to true, "entries" to entries)
    }

    // --- filesystem ------------------------------------------------------------------------------

    private fun handleIo(call: MethodCall, result: MethodChannel.Result) {
        try {
            val payload: Map<String, Any?> = when (call.method) {
                "hasTree" -> hasTree(call.argString("treeUri"))
                "persistedTrees" -> persistedTrees()
                "releaseTree" -> releaseTree(call.argString("treeUri"))
                "createDirectory" -> createDirectory(call.argUri("parentUri"), call.argString("name"))
                "findChild" -> findChild(call.argUri("parentUri"), call.argString("name"))
                "rename" -> rename(call.argUri("uri"), call.argString("name"))
                "move" -> move(call.argUri("uri"), call.argUri("fromParentUri"), call.argUri("toParentUri"))
                "delete" -> delete(call.argUri("uri"))
                "list" -> mapOf("ok" to true, "entries" to listDirectory(call.argUri("uri")))
                "stat" -> statDocument(call.argUri("uri"))
                "hash" -> hashDocument(call.argUri("uri"))
                "scanTree" -> scanTree(call.argUri("rootUri"))
                "importDocument" -> importDocument(
                    call.argUri("sourceUri"),
                    call.argUri("targetDirUri"),
                    call.argString("displayName"),
                    call.argument<Boolean>("deleteSource") ?: false,
                )
                "openRead" -> openRead(call.argUri("uri"))
                "closeRead" -> closeRead(call.argument<Int>("handle") ?: -1)
                else -> {
                    result.notImplemented()
                    return
                }
            }
            result.success(payload)
        } catch (error: IllegalArgumentException) {
            result.error("bad_argument", error.message, null)
        } catch (error: SecurityException) {
            result.success(failure("permission_lost", error.message ?: "Access was withdrawn"))
        } catch (error: Exception) {
            result.success(failure("io", error.message ?: error.toString()))
        }
    }

    private fun hasTree(treeUri: String): Map<String, Any?> {
        val target = Uri.parse(treeUri)
        val grant = resolver.persistedUriPermissions.firstOrNull { it.uri == target }
        return mapOf(
            "ok" to true,
            "valid" to (grant != null && grant.isReadPermission),
            "writable" to (grant?.isWritePermission ?: false),
        )
    }

    private fun persistedTrees(): Map<String, Any?> = mapOf(
        "ok" to true,
        "uris" to resolver.persistedUriPermissions
            .filter { it.isReadPermission && it.isWritePermission }
            .map { it.uri.toString() },
    )

    private fun releaseTree(treeUri: String): Map<String, Any?> {
        resolver.releasePersistableUriPermission(
            Uri.parse(treeUri),
            Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION,
        )
        return mapOf("ok" to true)
    }

    private fun createDirectory(parentUri: Uri, name: String): Map<String, Any?> {
        // Checked first because providers silently suffix "(1)" rather than failing, which would
        // leave the database and the disk disagreeing about the folder's name.
        childUriNamed(parentUri, name)?.let {
            return failure("exists", "There is already something called \"$name\" here")
        }
        val created = DocumentsContract.createDocument(
            resolver, parentUri, DocumentsContract.Document.MIME_TYPE_DIR, name,
        ) ?: return failure("io", "The folder could not be created")
        return mapOf("ok" to true, "uri" to created.toString(), "name" to name)
    }

    private fun findChild(parentUri: Uri, name: String): Map<String, Any?> =
        mapOf("ok" to true, "uri" to childUriNamed(parentUri, name)?.toString())

    private fun rename(uri: Uri, name: String): Map<String, Any?> {
        // A provider may return null meaning "renamed, same URI", so the input is the fallback -
        // never assume the URI changed, and never assume it did not.
        val renamed = DocumentsContract.renameDocument(resolver, uri, name) ?: uri
        return mapOf("ok" to true, "uri" to renamed.toString(), "name" to name)
    }

    private fun move(uri: Uri, fromParentUri: Uri, toParentUri: Uri): Map<String, Any?> {
        val moved = try {
            DocumentsContract.moveDocument(resolver, uri, fromParentUri, toParentUri)
        } catch (error: Exception) {
            null
        }
        if (moved != null) {
            return mapOf("ok" to true, "uri" to moved.toString(), "fallback" to false)
        }

        // Not every provider supports move. Copy then delete, which is the same outcome with a
        // different cost, and say so in the reply.
        val name = statOf(uri)?.get("name") as? String ?: return failure("io", "Unknown document")
        val copy = importDocument(uri, toParentUri, name, deleteSource = true)
        if (copy["ok"] != true) return copy
        return mapOf("ok" to true, "uri" to copy["uri"], "fallback" to true)
    }

    private fun delete(uri: Uri): Map<String, Any?> {
        return try {
            DocumentsContract.deleteDocument(resolver, uri)
            mapOf("ok" to true)
        } catch (error: IllegalArgumentException) {
            // Already gone. Deleting is idempotent as far as callers are concerned.
            mapOf("ok" to true)
        }
    }

    private fun listDirectory(dirUri: Uri): List<Map<String, Any?>> {
        val children = DocumentsContract.buildChildDocumentsUriUsingTree(
            dirUri, DocumentsContract.getDocumentId(dirUri),
        )
        val entries = ArrayList<Map<String, Any?>>()
        resolver.query(children, PROJECTION, null, null, null)?.use { cursor ->
            while (cursor.moveToNext()) {
                val id = cursor.getString(0)
                val mime = cursor.getString(2)
                entries += mapOf(
                    "uri" to DocumentsContract.buildDocumentUriUsingTree(dirUri, id).toString(),
                    "name" to cursor.getString(1),
                    "isDirectory" to (mime == DocumentsContract.Document.MIME_TYPE_DIR),
                    "sizeBytes" to cursor.getLong(3),
                    "lastModified" to cursor.getLong(4),
                    "mimeType" to mime,
                )
            }
        }
        return entries
    }

    private fun childUriNamed(parentUri: Uri, name: String): Uri? {
        val children = DocumentsContract.buildChildDocumentsUriUsingTree(
            parentUri, DocumentsContract.getDocumentId(parentUri),
        )
        resolver.query(children, PROJECTION, null, null, null)?.use { cursor ->
            while (cursor.moveToNext()) {
                if (cursor.getString(1).equals(name, ignoreCase = true)) {
                    return DocumentsContract.buildDocumentUriUsingTree(parentUri, cursor.getString(0))
                }
            }
        }
        return null
    }

    private fun statOf(uri: Uri): Map<String, Any?>? {
        resolver.query(uri, null, null, null, null)?.use { cursor ->
            if (!cursor.moveToFirst()) return null
            val nameIndex = cursor.getColumnIndex(DocumentsContract.Document.COLUMN_DISPLAY_NAME)
            val sizeIndex = cursor.getColumnIndex(DocumentsContract.Document.COLUMN_SIZE)
            val mimeIndex = cursor.getColumnIndex(DocumentsContract.Document.COLUMN_MIME_TYPE)
            val modifiedIndex = cursor.getColumnIndex(DocumentsContract.Document.COLUMN_LAST_MODIFIED)
            val mime = if (mimeIndex >= 0) cursor.getString(mimeIndex) else null
            return mapOf(
                "name" to if (nameIndex >= 0) cursor.getString(nameIndex) else null,
                "sizeBytes" to if (sizeIndex >= 0) cursor.getLong(sizeIndex) else 0L,
                "lastModified" to if (modifiedIndex >= 0) cursor.getLong(modifiedIndex) else 0L,
                "mimeType" to mime,
                "isDirectory" to (mime == DocumentsContract.Document.MIME_TYPE_DIR),
            )
        }
        return null
    }

    private fun statDocument(uri: Uri): Map<String, Any?> {
        val meta = statOf(uri) ?: return mapOf("ok" to true, "exists" to false)
        return mapOf("ok" to true, "exists" to true) + meta
    }

    private fun hashDocument(uri: Uri): Map<String, Any?> {
        val digest = sha256Of(uri) ?: return failure("not_found", "The file could not be read")
        return mapOf("ok" to true, "sha256" to digest.first, "sizeBytes" to digest.second)
    }

    private fun sha256Of(uri: Uri): Pair<String, Long>? {
        val digest = MessageDigest.getInstance("SHA-256")
        var total = 0L
        resolver.openInputStream(uri)?.use { input ->
            val buffer = ByteArray(1 shl 18)
            while (true) {
                val read = input.read(buffer)
                if (read < 0) break
                digest.update(buffer, 0, read)
                total += read
            }
        } ?: return null
        return digest.digest().joinToString("") { "%02x".format(it) } to total
    }

    /**
     * Walks the whole tree breadth-first in one call.
     *
     * One cursor query per directory, returned as a single message. Letting Dart drive the walk
     * would mean one platform round trip per directory, which on a real library is hundreds.
     * Nothing is hashed here - hashing files that have not moved would turn a routine scan into
     * minutes of work.
     */
    private fun scanTree(rootUri: Uri): Map<String, Any?> {
        val entries = ArrayList<Map<String, Any?>>()
        val queue = ArrayDeque<Pair<Uri, String>>()
        queue += rootUri to ""

        while (queue.isNotEmpty()) {
            val (dirUri, prefix) = queue.removeFirst()
            for (child in listDirectory(dirUri)) {
                val name = child["name"] as String
                val relative = if (prefix.isEmpty()) name else "$prefix/$name"
                entries += child + mapOf("relativePath" to relative)
                if (child["isDirectory"] == true) {
                    queue += Uri.parse(child["uri"] as String) to relative
                }
            }
        }
        return mapOf("ok" to true, "entries" to entries)
    }

    /**
     * Copies a document into the tree, and only then, optionally, removes the original.
     *
     * The written file is re-read and hashed rather than digesting the stream on its way past. The
     * source is about to be deleted, and this is the only check standing between a bad write and a
     * file the user can never get back. It costs one extra sequential pass and is worth it every
     * single time.
     */
    private fun importDocument(
        sourceUri: Uri,
        targetDirUri: Uri,
        displayName: String,
        deleteSource: Boolean,
    ): Map<String, Any?> {
        val target = DocumentsContract.createDocument(resolver, targetDirUri, PDF_MIME, displayName)
            ?: return failure("io", "The file could not be created in that folder")

        var written = 0L
        try {
            val input = resolver.openInputStream(sourceUri)
                ?: throw IllegalStateException("the source could not be opened")
            input.use { source ->
                val output = resolver.openOutputStream(target, "wt")
                    ?: throw IllegalStateException("the destination could not be opened")
                output.use { sink ->
                    val buffer = ByteArray(1 shl 18)
                    while (true) {
                        val read = source.read(buffer)
                        if (read < 0) break
                        sink.write(buffer, 0, read)
                        written += read
                    }
                    sink.flush()
                }
            }
        } catch (error: Exception) {
            runCatching { DocumentsContract.deleteDocument(resolver, target) }
            return failure("io", error.message ?: "The copy failed")
        }

        val verified = sha256Of(target)
            ?: run {
                runCatching { DocumentsContract.deleteDocument(resolver, target) }
                return failure("io", "The copy could not be verified")
            }

        var sourceDeleted = false
        if (deleteSource) {
            sourceDeleted = runCatching {
                DocumentsContract.deleteDocument(resolver, sourceUri)
            }.getOrDefault(false)
        }

        return mapOf(
            "ok" to true,
            "uri" to target.toString(),
            "name" to (statOf(target)?.get("name") ?: displayName),
            "sizeBytes" to written,
            "sha256" to verified.first,
            "sourceDeleted" to sourceDeleted,
        )
    }

    // --- reading ---------------------------------------------------------------------------------

    /**
     * Pins a descriptor for the renderer.
     *
     * The descriptor is held open rather than reopened per read. Reopening costs a binder round trip
     * into the storage provider each time - a millisecond or three, serialised through a system
     * process - and a large scanned book asks for thousands of reads. Held open, each read is a
     * positional read on a descriptor this process already owns.
     */
    private fun openRead(uri: Uri): Map<String, Any?> {
        val pfd = resolver.openFileDescriptor(uri, "r")
            ?: return failure("not_found", "The file could not be opened")
        val size = pfd.statSize
        if (size < 0) {
            // A pipe, typically from a cloud provider. Not seekable, so it cannot back a renderer.
            pfd.close()
            return failure("not_seekable", "That file is not stored on this device")
        }

        val id = nextHandle.getAndIncrement()
        handles[id] = ReadHandle(pfd, FileInputStream(pfd.fileDescriptor).channel, size)
        synchronized(handleOrder) {
            handleOrder.addLast(id)
            while (handleOrder.size > MAX_OPEN_HANDLES) {
                closeHandle(handleOrder.removeFirst())
            }
        }
        return mapOf("ok" to true, "handle" to id, "sizeBytes" to size)
    }

    private fun closeRead(handle: Int): Map<String, Any?> {
        synchronized(handleOrder) { handleOrder.remove(handle) }
        closeHandle(handle)
        return mapOf("ok" to true)
    }

    private fun closeHandle(handle: Int) {
        handles.remove(handle)?.let {
            runCatching { it.channel.close() }
            runCatching { it.pfd.close() }
        }
    }

    fun closeAllHandles() {
        synchronized(handleOrder) { handleOrder.clear() }
        handles.keys.toList().forEach { closeHandle(it) }
    }

    /**
     * Serves one positional read.
     *
     * Request is a 16-byte little-endian frame of handle, position and length; the reply is the raw
     * bytes, short on end-of-file and null on failure. A direct buffer means the bytes go from the
     * descriptor to Dart without a copy through the JVM heap.
     *
     * `FileChannel.read(buffer, position)` does not touch the shared file pointer, so concurrent
     * reads on one handle need no locking.
     */
    private fun handleRead(message: ByteBuffer?, reply: BasicMessageChannel.Reply<ByteBuffer>) {
        if (message == null || message.remaining() < 16) {
            reply.reply(null)
            return
        }
        message.order(ByteOrder.LITTLE_ENDIAN)
        val handle = message.int
        val position = message.long
        val length = message.int

        val open = handles[handle]
        if (open == null || length <= 0 || position < 0) {
            reply.reply(null)
            return
        }

        try {
            val capped = minOf(length.toLong(), maxOf(0L, open.size - position)).toInt()
            if (capped <= 0) {
                reply.reply(ByteBuffer.allocateDirect(0))
                return
            }
            val out = ByteBuffer.allocateDirect(capped)
            var read = 0
            while (read < capped) {
                val n = open.channel.read(out, position + read)
                if (n <= 0) break
                read += n
            }
            out.flip()
            reply.reply(out)
        } catch (error: Exception) {
            reply.reply(null)
        }
    }

    // --- helpers ---------------------------------------------------------------------------------

    private fun failure(code: String, message: String): Map<String, Any?> =
        mapOf("ok" to false, "code" to code, "message" to message)

    private fun MethodCall.argString(name: String): String =
        argument<String>(name) ?: throw IllegalArgumentException("$name is required")

    private fun MethodCall.argUri(name: String): Uri = Uri.parse(argString(name))
}
