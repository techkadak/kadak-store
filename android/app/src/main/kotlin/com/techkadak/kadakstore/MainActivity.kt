package com.techkadak.kadakstore

import android.content.ClipData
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
import java.io.FileOutputStream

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
                        result.success(mapOf("ok" to false, "reason" to "missing"))
                    } else {
                        result.success(installApk(path))
                    }
                }
                "validateApk" -> {
                    val path = call.argument<String>("path")
                    result.success(
                        !path.isNullOrEmpty() && isValidApk(File(path))
                    )
                }
                "openApkFile" -> {
                    val path = call.argument<String>("path")
                    result.success(!path.isNullOrEmpty() && openApkFile(path))
                }
                "shareApk" -> {
                    val path = call.argument<String>("path")
                    val name = call.argument<String>("name") ?: "App"
                    result.success(!path.isNullOrEmpty() && shareApk(path, name))
                }
                "openInstallSettings" -> result.success(openInstallSettings())
                "appVersion" -> result.success(installedVersion(packageName))
                "installedVersion" -> {
                    val pkg = call.argument<String>("package")
                    result.success(pkg?.let { installedVersion(it) })
                }
                "apkPackage" -> {
                    val path = call.argument<String>("path")
                    result.success(path?.let { apkPackage(it) })
                }
                "installedState" -> {
                    val pkg = call.argument<String>("package")
                    result.success(pkg?.let { installedState(it) })
                }
                "openApp" -> {
                    val pkg = call.argument<String>("package")
                    result.success(!pkg.isNullOrEmpty() && openApp(pkg))
                }
                "uninstallApp" -> {
                    val pkg = call.argument<String>("package")
                    result.success(!pkg.isNullOrEmpty() && uninstallApp(pkg))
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

    /// Reason ke saath result — Dart user ko asal wajah dikhata hai.
    /// Pehle sirf true/false milta tha, isliye "installer nahi khula"
    /// ke aage kuch pata nahi chalta tha.
    private fun installApk(path: String): Map<String, Any> {
        val source = File(path)
        if (!source.exists() || source.length() == 0L) {
            return mapOf("ok" to false, "reason" to "missing")
        }
        if (!canRequestInstall()) {
            return mapOf("ok" to false, "reason" to "no_permission")
        }
        // Asal APK hai ya nahi — HTML error page / adhoori file /
        // split bundle installer khol hi nahi pata.
        if (!isValidApk(source)) {
            return mapOf("ok" to false, "reason" to "invalid_apk")
        }
        // Hamesha cache/install mein saaf .apk naam se copy karo:
        // FileProvider root mismatch aur ajeeb filename dono khatam.
        val staged = stageForInstall(source)
            ?: return mapOf("ok" to false, "reason" to "stage_failed")
        if (!isValidApk(staged)) {
            return mapOf("ok" to false, "reason" to "invalid_apk")
        }
        val uri = try {
            FileProvider.getUriForFile(this, "$packageName.fileprovider", staged)
        } catch (e: Exception) {
            return mapOf("ok" to false, "reason" to "fileprovider")
        }
        // Pehle ACTION_VIEW, phir ACTION_INSTALL_PACKAGE — kuch OEM
        // ROMs ek ko rokte hain, dusra chal jata hai.
        for (action in listOf(Intent.ACTION_VIEW, Intent.ACTION_INSTALL_PACKAGE)) {
            if (openInstaller(action, uri)) {
                return mapOf("ok" to true, "reason" to "opened")
            }
        }
        return mapOf("ok" to false, "reason" to "no_installer")
    }

    private fun isValidApk(file: File): Boolean {
        return try {
            val info = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                packageManager.getPackageArchiveInfo(
                    file.absolutePath,
                    PackageManager.PackageInfoFlags.of(0)
                )
            } else {
                @Suppress("DEPRECATION")
                packageManager.getPackageArchiveInfo(file.absolutePath, 0)
            }
            info != null && !info.packageName.isNullOrEmpty()
        } catch (e: Exception) {
            false
        }
    }

    private fun stageForInstall(source: File): File? {
        return try {
            val dir = File(cacheDir, "install").apply { mkdirs() }
            val safe = source.nameWithoutExtension
                .replace(Regex("[^A-Za-z0-9_-]"), "_")
                .ifEmpty { "kadak-app" }
            val copy = File(dir, "$safe.apk")
            if (source.absolutePath != copy.absolutePath) {
                source.inputStream().use { input ->
                    FileOutputStream(copy).use { output ->
                        input.copyTo(output)
                        output.flush()
                        output.fd.sync()
                    }
                }
            }
            copy.setReadable(true, false)
            if (copy.length() == source.length()) copy else null
        } catch (e: Exception) {
            null
        }
    }

    private fun openInstaller(action: String, uri: Uri): Boolean {
        val intent = Intent(action).apply {
            setDataAndType(uri, "application/vnd.android.package-archive")
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            clipData = ClipData.newRawUri("", uri)
            if (action == Intent.ACTION_INSTALL_PACKAGE) {
                putExtra(Intent.EXTRA_NOT_UNKNOWN_SOURCE, true)
                putExtra(Intent.EXTRA_RETURN_RESULT, false)
            }
        }
        // Installer package ko URI padhne ki saaf permission do —
        // sirf flag kuch OEM par kaafi nahi hota.
        try {
            val resolved = packageManager.queryIntentActivities(
                intent, PackageManager.MATCH_DEFAULT_ONLY
            )
            if (resolved.isEmpty()) return false
            for (info in resolved) {
                grantUriPermission(
                    info.activityInfo.packageName,
                    uri,
                    Intent.FLAG_GRANT_READ_URI_PERMISSION
                )
            }
        } catch (e: Exception) {
            // Query fail ho toh bhi startActivity try karo.
        }
        return try {
            startActivity(intent)
            true
        } catch (e: Exception) {
            false
        }
    }

    /// Downloaded APK ko viewer/installer chooser mein kholo.
    private fun openApkFile(path: String): Boolean {
        val source = File(path)
        if (!source.exists() || source.length() == 0L) return false
        val staged = stageForInstall(source) ?: return false
        val uri = try {
            FileProvider.getUriForFile(this, "$packageName.fileprovider", staged)
        } catch (e: Exception) {
            return false
        }
        val intent = Intent(Intent.ACTION_VIEW).apply {
            setDataAndType(uri, "application/vnd.android.package-archive")
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            clipData = ClipData.newRawUri("", uri)
        }
        return try {
            startActivity(Intent.createChooser(intent, "APK kholo").apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            })
            true
        } catch (e: Exception) {
            false
        }
    }

    /// Downloaded APK share sheet se bhejo (FileProvider URI, grant ke saath).
    private fun shareApk(path: String, name: String): Boolean {
        val source = File(path)
        if (!source.exists() || source.length() == 0L) return false
        val staged = stageForInstall(source) ?: return false
        val uri = try {
            FileProvider.getUriForFile(this, "$packageName.fileprovider", staged)
        } catch (e: Exception) {
            return false
        }
        val intent = Intent(Intent.ACTION_SEND).apply {
            type = "application/vnd.android.package-archive"
            putExtra(Intent.EXTRA_STREAM, uri)
            putExtra(Intent.EXTRA_SUBJECT, "$name APK — Kadak Store")
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            clipData = ClipData.newRawUri("", uri)
        }
        return try {
            startActivity(Intent.createChooser(intent, "$name APK share karo").apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            })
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

    private fun apkPackage(path: String): String? {
        return try {
            val info = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                packageManager.getPackageArchiveInfo(
                    path,
                    PackageManager.PackageInfoFlags.of(0)
                )
            } else {
                @Suppress("DEPRECATION")
                packageManager.getPackageArchiveInfo(path, 0)
            }
            info?.packageName
        } catch (e: Exception) {
            null
        }
    }

    private fun installedState(packageName: String): Map<String, Any?> {
        val version = installedVersion(packageName)
        val launch = packageManager.getLaunchIntentForPackage(packageName)
        return mapOf(
            "installed" to (version != null),
            "version" to version,
            "launchable" to (launch != null)
        )
    }

    private fun openApp(packageName: String): Boolean {
        val intent = packageManager.getLaunchIntentForPackage(packageName)
            ?: return false
        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        return try {
            startActivity(intent)
            true
        } catch (e: Exception) {
            false
        }
    }

    private fun uninstallApp(packageName: String): Boolean {
        if (installedVersion(packageName) == null) return false
        val intent = Intent(
            Intent.ACTION_DELETE,
            Uri.parse("package:$packageName")
        ).apply { addFlags(Intent.FLAG_ACTIVITY_NEW_TASK) }
        return try {
            startActivity(intent)
            true
        } catch (e: Exception) {
            false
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
