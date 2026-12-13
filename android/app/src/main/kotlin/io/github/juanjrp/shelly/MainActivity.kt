package io.github.juanjrp.shelly

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.view.WindowManager
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

// FlutterFragmentActivity is required by local_auth's biometric prompt.
class MainActivity : FlutterFragmentActivity() {
    private val folders by lazy { FolderChannel(this) }

    @Deprecated("Still the only callback for a plain startActivityForResult")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == FolderChannel.PICK_REQUEST) folders.onPicked(resultCode, data)
        if (requestCode == FolderChannel.OPEN_TEXT_REQUEST) folders.onTextOpened(resultCode, data)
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
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "shelly/sessions").setMethodCallHandler { call, result ->
            if (call.method == "alert") {
                SessionService.alert(this, call.argument<String>("title")!!, call.argument<String>("body")!!)
                return@setMethodCallHandler result.success(null)
            }
            if (call.method != "update") return@setMethodCallHandler result.notImplemented()
            @Suppress("UNCHECKED_CAST")
            val titles = call.arguments as List<String>
            if (titles.isNotEmpty() && Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
                checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED
            ) {
                requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 0)
            }
            SessionService.update(this, titles)
            result.success(null)
        }
    }
}
