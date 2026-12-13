package io.github.juanjrp.shelly

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.os.Handler
import android.os.Looper
import android.provider.DocumentsContract
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.Executors

/** Files inside folders picked with the Storage Access Framework: the sync file and the file browser. */
class FolderChannel(private val activity: Activity) : MethodChannel.MethodCallHandler {
    companion object {
        const val PICK_REQUEST = 4210
        const val OPEN_TEXT_REQUEST = 4211
        const val PICK_FILES_REQUEST = 4212
    }

    private val io = Executors.newSingleThreadExecutor()
    private val main = Handler(Looper.getMainLooper())
    private var pending: MethodChannel.Result? = null

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "pick" -> pick(result)
            "openText" -> openText(result)
            "pickFiles" -> pickFiles(result)
            "copyUri" -> background(result) {
                val source = Uri.parse(call.argument<String>("uri"))
                activity.contentResolver.openInputStream(source)?.use { input ->
                    java.io.File(call.argument<String>("path")!!).outputStream().use { input.copyTo(it) }
                } ?: error("No se pudo abrir el archivo")
                null
            }
            "read" -> background(result) { read(Uri.parse(call.argument<String>("uri")), call.argument<String>("name")!!) }
            "write" -> background(result) {
                write(Uri.parse(call.argument<String>("uri")), call.argument<String>("name")!!, call.argument<ByteArray>("bytes")!!)
                null
            }
            "list" -> background(result) { list(Uri.parse(call.argument<String>("uri")), call.argument<String>("dir")) }
            "copyIn" -> background(result) {
                copyIn(Uri.parse(call.argument<String>("uri")), call.argument<String>("doc")!!, call.argument<String>("path")!!)
                null
            }
            "copyOut" -> background(result) {
                copyOut(
                    Uri.parse(call.argument<String>("uri")),
                    call.argument<String>("dir"),
                    call.argument<String>("name")!!,
                    call.argument<String>("path")!!,
                )
                null
            }
            "delete" -> background(result) {
                val tree = Uri.parse(call.argument<String>("uri"))
                DocumentsContract.deleteDocument(
                    activity.contentResolver,
                    DocumentsContract.buildDocumentUriUsingTree(tree, call.argument<String>("doc")!!),
                )
                null
            }
            else -> result.notImplemented()
        }
    }

    private fun pick(result: MethodChannel.Result) {
        pending?.success(null)
        pending = result
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT_TREE).addFlags(
            Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION or
                Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION,
        )
        activity.startActivityForResult(intent, PICK_REQUEST)
    }

    private var pendingText: MethodChannel.Result? = null

    private fun openText(result: MethodChannel.Result) {
        pendingText?.success(null)
        pendingText = result
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).addCategory(Intent.CATEGORY_OPENABLE).setType("*/*")
        activity.startActivityForResult(intent, OPEN_TEXT_REQUEST)
    }

    private var pendingFiles: MethodChannel.Result? = null

    private fun pickFiles(result: MethodChannel.Result) {
        pendingFiles?.success(null)
        pendingFiles = result
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).addCategory(Intent.CATEGORY_OPENABLE).setType("*/*")
            .putExtra(Intent.EXTRA_ALLOW_MULTIPLE, true)
        activity.startActivityForResult(intent, PICK_FILES_REQUEST)
    }

    fun onFilesPicked(resultCode: Int, data: Intent?) {
        val result = pendingFiles ?: return
        pendingFiles = null
        if (resultCode != Activity.RESULT_OK || data == null) return result.success(null)
        val uris = data.clipData?.let { clip -> (0 until clip.itemCount).map { clip.getItemAt(it).uri } }
            ?: listOfNotNull(data.data)
        background(result) {
            val columns = arrayOf(android.provider.OpenableColumns.DISPLAY_NAME, android.provider.OpenableColumns.SIZE)
            uris.map { uri ->
                var name: String? = null
                var size = 0L
                activity.contentResolver.query(uri, columns, null, null, null)?.use { cursor ->
                    if (cursor.moveToFirst()) {
                        name = cursor.getString(0)
                        if (!cursor.isNull(1)) size = cursor.getLong(1)
                    }
                }
                mapOf("uri" to uri.toString(), "name" to (name ?: uri.lastPathSegment ?: "archivo"), "size" to size)
            }
        }
    }

    fun onTextOpened(resultCode: Int, data: Intent?) {
        val result = pendingText ?: return
        pendingText = null
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) return result.success(null)
        background(result) { activity.contentResolver.openInputStream(uri)?.use { it.readBytes().toString(Charsets.UTF_8) } }
    }

    fun onPicked(resultCode: Int, data: Intent?) {
        val result = pending ?: return
        pending = null
        val tree = data?.data
        if (resultCode != Activity.RESULT_OK || tree == null) return result.success(null)
        // Without a persisted grant the folder is unreadable after the app restarts.
        activity.contentResolver.takePersistableUriPermission(
            tree,
            Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION,
        )
        val folder = DocumentsContract.buildDocumentUriUsingTree(tree, DocumentsContract.getTreeDocumentId(tree))
        val name = activity.contentResolver.query(folder, arrayOf(DocumentsContract.Document.COLUMN_DISPLAY_NAME), null, null, null)
            ?.use { if (it.moveToFirst()) it.getString(0) else null } ?: "Carpeta"
        result.success(mapOf("uri" to tree.toString(), "name" to name))
    }

    private fun background(result: MethodChannel.Result, action: () -> Any?) {
        io.execute {
            try {
                val value = action()
                main.post { result.success(value) }
            } catch (e: Exception) {
                main.post { result.error("folder", e.message ?: e.javaClass.simpleName, null) }
            }
        }
    }

    private fun find(tree: Uri, name: String): Uri? {
        val children = DocumentsContract.buildChildDocumentsUriUsingTree(tree, DocumentsContract.getTreeDocumentId(tree))
        val columns = arrayOf(DocumentsContract.Document.COLUMN_DOCUMENT_ID, DocumentsContract.Document.COLUMN_DISPLAY_NAME)
        activity.contentResolver.query(children, columns, null, null, null)?.use {
            while (it.moveToNext()) {
                if (it.getString(1) == name) return DocumentsContract.buildDocumentUriUsingTree(tree, it.getString(0))
            }
        }
        return null
    }

    private fun read(tree: Uri, name: String): ByteArray? {
        val file = find(tree, name) ?: return null
        return activity.contentResolver.openInputStream(file)?.use { it.readBytes() }
    }

    private fun write(tree: Uri, name: String, bytes: ByteArray) {
        val file = find(tree, name) ?: DocumentsContract.createDocument(
            activity.contentResolver,
            DocumentsContract.buildDocumentUriUsingTree(tree, DocumentsContract.getTreeDocumentId(tree)),
            "application/octet-stream",
            name,
        ) ?: error("No se pudo crear $name")
        activity.contentResolver.openOutputStream(file, "wt")?.use { it.write(bytes) } ?: error("No se pudo abrir $name")
    }

    private fun list(tree: Uri, dir: String?): List<Map<String, Any?>> {
        val parent = dir ?: DocumentsContract.getTreeDocumentId(tree)
        val children = DocumentsContract.buildChildDocumentsUriUsingTree(tree, parent)
        val columns = arrayOf(
            DocumentsContract.Document.COLUMN_DOCUMENT_ID,
            DocumentsContract.Document.COLUMN_DISPLAY_NAME,
            DocumentsContract.Document.COLUMN_MIME_TYPE,
            DocumentsContract.Document.COLUMN_SIZE,
            DocumentsContract.Document.COLUMN_LAST_MODIFIED,
        )
        val entries = mutableListOf<Map<String, Any?>>()
        activity.contentResolver.query(children, columns, null, null, null)?.use {
            while (it.moveToNext()) {
                entries.add(
                    mapOf(
                        "id" to it.getString(0),
                        "name" to it.getString(1),
                        "dir" to (it.getString(2) == DocumentsContract.Document.MIME_TYPE_DIR),
                        "size" to (if (it.isNull(3)) 0L else it.getLong(3)),
                        "modified" to (if (it.isNull(4)) null else it.getLong(4)),
                    ),
                )
            }
        }
        return entries
    }

    private fun copyIn(tree: Uri, doc: String, path: String) {
        val source = DocumentsContract.buildDocumentUriUsingTree(tree, doc)
        activity.contentResolver.openInputStream(source)?.use { input ->
            java.io.File(path).outputStream().use { input.copyTo(it) }
        } ?: error("No se pudo abrir el archivo")
    }

    /** Replaces a file with the same name, as a copy to a folder usually does. */
    private fun copyOut(tree: Uri, dir: String?, name: String, path: String) {
        val parentId = dir ?: DocumentsContract.getTreeDocumentId(tree)
        val existing = list(tree, parentId).firstOrNull { it["name"] == name && it["dir"] == false }?.get("id") as String?
        val target = existing?.let { DocumentsContract.buildDocumentUriUsingTree(tree, it) } ?: DocumentsContract.createDocument(
            activity.contentResolver,
            DocumentsContract.buildDocumentUriUsingTree(tree, parentId),
            "application/octet-stream",
            name,
        ) ?: error("No se pudo crear $name")
        activity.contentResolver.openOutputStream(target, "wt")?.use { output ->
            java.io.File(path).inputStream().use { it.copyTo(output) }
        } ?: error("No se pudo abrir $name")
    }
}
