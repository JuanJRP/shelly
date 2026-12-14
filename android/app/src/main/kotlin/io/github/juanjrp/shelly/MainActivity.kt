package io.github.juanjrp.shelly

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import android.view.WindowManager
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

// FlutterFragmentActivity is required by local_auth's biometric prompt.
class MainActivity : FlutterFragmentActivity() {
    private val folders by lazy { FolderChannel(this) }

    @Deprecated("Still the only callback for a plain startActivityForResult")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == FolderChannel.PICK_REQUEST) folders.onPicked(resultCode, data)
        if (requestCode == FolderChannel.OPEN_TEXT_REQUEST) folders.onTextOpened(resultCode, data)
        if (requestCode == FolderChannel.PICK_FILES_REQUEST) folders.onFilesPicked(resultCode, data)
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        SessionService.onDisconnectAll = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "shelly/window").setMethodCallHandler { call, result ->
            if (call.method != "setHiddenInRecents") return@setMethodCallHandler result.notImplemented()
            val hidden = call.arguments as Boolean
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                // Hides only the recents thumbnail; screenshots keep working.
                setRecentsScreenshotEnabled(!hidden)
            } else if (hidden) {
                window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
            } else {
                window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
            }
            result.success(null)
        }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "shelly/folder").setMethodCallHandler(folders)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "shelly/update").setMethodCallHandler { call, result ->
            when (call.method) {
                "abis" -> result.success(Build.SUPPORTED_ABIS.toList())
                "canInstall" -> result.success(
                    Build.VERSION.SDK_INT < Build.VERSION_CODES.O || packageManager.canRequestPackageInstalls()
                )
                "allowInstall" -> {
                    startActivity(Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES, Uri.parse("package:$packageName")))
                    result.success(null)
                }
                "install" -> {
                    val apk = FileProvider.getUriForFile(this, "$packageName.updates", File(call.arguments as String))
                    startActivity(
                        Intent(Intent.ACTION_VIEW)
                            .setDataAndType(apk, "application/vnd.android.package-archive")
                            .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_ACTIVITY_NEW_TASK)
                    )
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
        val sessions = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "shelly/sessions")
        SessionService.onDisconnectAll = { sessions.invokeMethod("disconnectAll", null) }
        sessions.setMethodCallHandler { call, result ->
            if (call.method == "alert") {
                SessionService.alert(
                    this,
                    call.argument<String>("title")!!,
                    call.argument<String>("body")!!,
                    call.argument<String>("channel")!!,
                )
                return@setMethodCallHandler result.success(null)
            }
            if (call.method != "update") return@setMethodCallHandler result.notImplemented()
            val titles = call.argument<List<String>>("titles")!!
            if (titles.isNotEmpty() && Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
                checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED
            ) {
                requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 0)
            }
            SessionService.update(
                this,
                titles,
                arrayListOf(call.argument<String>("channel")!!, call.argument<String>("title")!!, call.argument<String>("action")!!),
            )
            result.success(null)
        }
    }
}
