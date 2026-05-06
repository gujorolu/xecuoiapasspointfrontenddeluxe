package com.xecuoia.passpoint

import android.content.Intent
import android.net.Uri
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {

    companion object {
        private const val CHANNEL = "com.xecuoia.passpoint/open_file"
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                if (call.method == "openFile") {
                    val path = call.argument<String>("path")
                    if (path == null) {
                        result.error("INVALID_ARG", "Missing path", null)
                        return@setMethodCallHandler
                    }
                    try {
                        val file = File(path)
                        val uri: Uri = FileProvider.getUriForFile(
                            this,
                            "${applicationContext.packageName}.fileProvider",
                            file
                        )
                        val mimeTypes = listOf(
                            "application/x-wifi-config",
                            "application/x-passpoint-profile",
                            "application/octet-stream"
                        )
                        var launched = false
                        for (mime in mimeTypes) {
                            val intent = Intent(Intent.ACTION_VIEW).apply {
                                setDataAndType(uri, mime)
                                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            }
                            if (packageManager.queryIntentActivities(intent, 0).isNotEmpty()) {
                                startActivity(intent)
                                launched = true
                                break
                            }
                        }
                        if (launched) {
                            result.success(null)
                        } else {
                            result.error("NO_HANDLER", "No app can handle this file", null)
                        }
                    } catch (e: Exception) {
                        result.error("OPEN_FAILED", e.message, null)
                    }
                } else {
                    result.notImplemented()
                }
            }
    }
}
