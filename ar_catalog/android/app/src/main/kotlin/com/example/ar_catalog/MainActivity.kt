package com.example.ar_catalog

import android.content.ActivityNotFoundException
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "ar_catalog/ar_availability")
            .setMethodCallHandler { call, result ->
                if (call.method != "checkAvailability") {
                    result.notImplemented()
                } else {
                    result.success(when {
                        !isAppEnabled("com.google.ar.core") -> "missing-arcore"
                        !isAppEnabled("com.google.android.googlequicksearchbox") -> "missing-google-app"
                        else -> "packages-present"
                    })
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "ar_catalog/webxr")
            .setMethodCallHandler { call, result ->
                if (call.method != "open") {
                    result.notImplemented()
                } else {
                    val raw = call.arguments as? String
                    val uri = raw?.let { Uri.parse(it) }
                    if (uri == null || uri.scheme != "https" ||
                        uri.host.isNullOrBlank() || uri.userInfo != null) {
                        result.error("invalid-url", "Требуется HTTPS-адрес WebXR.", null)
                    } else {
                        try {
                            startActivity(Intent(Intent.ACTION_VIEW, uri).apply {
                                addCategory(Intent.CATEGORY_BROWSABLE)
                                setPackage("com.android.chrome")
                            })
                            result.success(null)
                        } catch (_: ActivityNotFoundException) {
                            result.error("no-chrome", "Установите или включите Google Chrome.", null)
                        } catch (_: SecurityException) {
                            result.error("browser-blocked", "Не удалось открыть Chrome.", null)
                        }
                    }
                }
            }
    }

    @Suppress("DEPRECATION")
    private fun isAppEnabled(name: String): Boolean = try {
        packageManager.getApplicationInfo(name, 0).enabled
    } catch (_: PackageManager.NameNotFoundException) {
        false
    }
}
