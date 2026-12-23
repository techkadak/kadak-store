package com.techkadak.kadakstore

import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

/// Native entry point. Kotlin sirf wahan jahan Flutter plugin sahi kaam
/// nahi kar sakta: APK installer handoff (FileProvider + official
/// Android installer, silent install kabhi nahi), installed version.
class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "kadak_store/installer"
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "canInstall" -> result.success(canRequestInstall())
                "installApk" -> {
                    val path = call.argument<String>("path")
                    if (path.isNullOrEmpty()) {
                        result.success(false)
                    } else {
                        result.success(installApk(path))
                    }
                }
                "openInstallSettings" -> result.success(openInstallSettings())
                "appVersion" -> result.success(installedVersion(packageName))
                "installedVersion" -> {
                    val pkg = call.argument<String>("package")
                    result.success(pkg?.let { installedVersion(it) })
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun canRequestInstall(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            packageManager.canRequestPackageInstalls()
        } else {
            true
        }
    }

    private fun installApk(path: String): Boolean {
        val file = File(path)
        if (!file.exists() || file.length() == 0L) return false
        if (!canRequestInstall()) return false
        // Pehle seedha file se, woh fail ho (FileProvider root mismatch —
        // documents folder file_paths mein nahi tha, isliye 2-3 click par
        // bhi installer nahi khulta tha) toh cache mein copy karke.
        return openInstaller(file) || run {
            try {
                val dir = File(cacheDir, "install").apply { mkdirs() }
                val copy = File(dir, file.name)
                file.inputStream().use { input ->
                    copy.outputStream().use { input.copyTo(it) }
                }
                openInstaller(copy)
            } catch (e: Exception) {
                false
            }
        }
    }

    private fun openInstaller(file: File): Boolean {
        return try {
            val uri = FileProvider.getUriForFile(
                this,
                "$packageName.fileprovider",
                file
            )
            val intent = Intent(Intent.ACTION_VIEW).apply {
                setDataAndType(uri, "application/vnd.android.package-archive")
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                clipData = android.content.ClipData.newRawUri("", uri)
            }
            startActivity(intent)
            true
        } catch (e: Exception) {
            false
        }
    }

    private fun openInstallSettings(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return true
        val intent = Intent(
            Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
            Uri.parse("package:$packageName")
        )
        return try {
            startActivity(intent)
            true
        } catch (e: Exception) {
            try {
                startActivity(Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES))
                true
            } catch (e2: Exception) {
                false
            }
        }
    }

    private fun installedVersion(packageName: String): String? {
        return try {
            val info = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                packageManager.getPackageInfo(
                    packageName,
                    PackageManager.PackageInfoFlags.of(0)
                )
            } else {
                @Suppress("DEPRECATION")
                packageManager.getPackageInfo(packageName, 0)
            }
            info.versionName
        } catch (e: PackageManager.NameNotFoundException) {
            null
        }
    }
}
