package com.bebegimvebiz.app

import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.content.FileProvider
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : AudioServiceActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "bebegim/itme").setMethodCallHandler { c, r ->
            if (c.method == "planla") {
                Itme.planla(applicationContext, c.arguments as String)
                r.success(null)
            } else {
                r.notImplemented()
            }
        }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "bebegim/guncelleme").setMethodCallHandler { c, r ->
            try {
                when (c.method) {
                    "izinVar" -> r.success(Build.VERSION.SDK_INT < 26 || packageManager.canRequestPackageInstalls())
                    "izinIste" -> {
                        if (Build.VERSION.SDK_INT >= 26) {
                            startActivity(Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES, Uri.parse("package:$packageName")))
                        }
                        r.success(null)
                    }
                    "kur" -> {
                        val uri = FileProvider.getUriForFile(this, "$packageName.guncelleme", File(c.argument<String>("yol")!!))
                        startActivity(Intent(Intent.ACTION_VIEW).apply {
                            setDataAndType(uri, "application/vnd.android.package-archive")
                            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_ACTIVITY_NEW_TASK)
                        })
                        r.success(null)
                    }
                    else -> r.notImplemented()
                }
            } catch (e: Exception) {
                r.error("guncelleme", e.message, null)
            }
        }
    }
}
