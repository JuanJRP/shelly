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

/** Reads and writes one file inside a folder picked with the Storage Access Framework. */
class FolderChannel(private val activity: Activity) : MethodChannel.MethodCallHandler {
    companion object {
        const val PICK_REQUEST = 4210
        const val OPEN_TEXT_REQUEST = 4211
    }

    private val io = Executors.newSingleThreadExecutor()
    private val main = Handler(Looper.getMainLooper())
    private var pending: MethodChannel.Result? = null

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "pick" -> pick(result)
            "openText" -> openText(result)
            "read" -> background(result) { read(Uri.parse(call.argument<String>("uri")), call.argument<String>("name")!!) }
            "write" -> background(result) {
                write(Uri.parse(call.argument<String>("uri")), call.argument<String>("name")!!, call.argument<ByteArray>("bytes")!!)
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
}
