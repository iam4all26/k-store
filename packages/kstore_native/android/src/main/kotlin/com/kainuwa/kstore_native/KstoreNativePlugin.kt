package com.kainuwa.kstore_native

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.provider.Settings
import androidx.core.content.FileProvider
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.OpenableColumns
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.PluginRegistry
import java.io.File

/** Saved settings, opening web links, the app's version number, and picking a file. */
class KstoreNativePlugin : FlutterPlugin, MethodChannel.MethodCallHandler,
    ActivityAware, PluginRegistry.ActivityResultListener {
    private var channel: MethodChannel? = null
    private var appContext: Context? = null
    private var activity: Activity? = null
    private var binding: ActivityPluginBinding? = null
    private var pendingPick: MethodChannel.Result? = null
    private val pickCode = 7421

    override fun onAttachedToActivity(b: ActivityPluginBinding) {
        activity = b.activity
        binding = b
        b.addActivityResultListener(this)
    }

    override fun onDetachedFromActivityForConfigChanges() = detach()
    override fun onReattachedToActivityForConfigChanges(b: ActivityPluginBinding) = onAttachedToActivity(b)
    override fun onDetachedFromActivity() = detach()

    private fun detach() {
        binding?.removeActivityResultListener(this)
        binding = null
        activity = null
    }

    private fun startPick(types: List<String>, result: MethodChannel.Result) {
        val act = activity
        if (act == null || pendingPick != null) {
            result.success(null)
            return
        }
        pendingPick = result
        try {
            val intent = Intent(Intent.ACTION_OPEN_DOCUMENT)
            intent.addCategory(Intent.CATEGORY_OPENABLE)
            intent.type = "*/*"
            if (types.isNotEmpty()) intent.putExtra(Intent.EXTRA_MIME_TYPES, types.toTypedArray())
            act.startActivityForResult(intent, pickCode)
        } catch (e: Exception) {
            pendingPick = null
            result.success(null)
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        if (requestCode != pickCode) return false
        val res = pendingPick ?: return true
        pendingPick = null
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            res.success(null)
            return true
        }
        val ctx = appContext
        if (ctx == null) {
            res.success(null)
            return true
        }
        // Copy to the app's cache on a background thread (APK files can be large).
        Thread {
            var reply: Any? = null
            try {
                var name = "file"
                ctx.contentResolver.query(uri, null, null, null, null)?.use { c ->
                    val i = c.getColumnIndex(OpenableColumns.DISPLAY_NAME)
                    if (i >= 0 && c.moveToFirst()) name = c.getString(i) ?: "file"
                }
                name = name.replace(Regex("[^A-Za-z0-9._-]"), "_")
                val dir = File(ctx.cacheDir, "picks")
                dir.mkdirs()
                dir.listFiles()?.forEach { it.delete() }
                val out = File(dir, name)
                ctx.contentResolver.openInputStream(uri)?.use { input ->
                    out.outputStream().use { input.copyTo(it) }
                }
                reply = mapOf("path" to out.absolutePath, "name" to name, "size" to out.length())
            } catch (e: Exception) {
                reply = null
            }
            Handler(Looper.getMainLooper()).post { res.success(reply) }
        }.start()
        return true
    }

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        appContext = binding.applicationContext
        channel = MethodChannel(binding.binaryMessenger, "com.kainuwa.kstore/native")
        channel?.setMethodCallHandler(this)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel?.setMethodCallHandler(null)
        channel = null
        appContext = null
    }

    private fun prefs() = appContext?.getSharedPreferences("kstore_prefs", Context.MODE_PRIVATE)

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "getPref" -> {
                val key = call.argument<String>("key")
                result.success(if (key == null) null else prefs()?.getString(key, null))
            }
            "setPref" -> {
                val key = call.argument<String>("key")
                val value = call.argument<String>("value")
                if (key != null && value != null) prefs()?.edit()?.putString(key, value)?.apply()
                result.success(true)
            }
            "removePref" -> {
                val key = call.argument<String>("key")
                if (key != null) prefs()?.edit()?.remove(key)?.apply()
                result.success(true)
            }
            "openUrl" -> {
                val url = call.argument<String>("url") ?: ""
                val ctx = appContext
                if (ctx == null || !(url.startsWith("https://") || url.startsWith("http://"))) {
                    result.success(false)
                } else {
                    try {
                        val intent = Intent(Intent.ACTION_VIEW, Uri.parse(url))
                        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        ctx.startActivity(intent)
                        result.success(true)
                    } catch (e: Exception) {
                        result.success(false)
                    }
                }
            }
            "installApk" -> result.success(installApk(call.argument<String>("path") ?: ""))
            "installedVersions" -> {
                val names = call.argument<List<String>>("packages") ?: emptyList()
                result.success(installedVersions(names))
            }
            "openApp" -> result.success(openApp(call.argument<String>("package") ?: ""))
            "iconCacheDir" -> {
                val ctx = appContext
                if (ctx == null) {
                    result.success(null)
                } else {
                    val dir = File(ctx.filesDir, "image_cache")
                    dir.mkdirs()
                    result.success(dir.absolutePath)
                }
            }
            "downloadsDir" -> {
                val ctx = appContext
                if (ctx == null) {
                    result.success(null)
                } else {
                    val dir = File(ctx.filesDir, "downloads")
                    dir.mkdirs()
                    result.success(dir.absolutePath)
                }
            }
            "pickFile" -> {
                val types = call.argument<List<String>>("types") ?: emptyList()
                startPick(types, result)
            }
            "appVersion" -> {
                val ctx = appContext
                if (ctx == null) {
                    result.success(null)
                } else {
                    try {
                        val info = ctx.packageManager.getPackageInfo(ctx.packageName, 0)
                        val code = if (Build.VERSION.SDK_INT >= 28) info.longVersionCode else info.versionCode.toLong()
                        result.success(mapOf("name" to (info.versionName ?: ""), "code" to code))
                    } catch (e: Exception) {
                        result.success(null)
                    }
                }
            }
            else -> result.notImplemented()
        }
    }

    /** Starts the system installer for a downloaded APK. Returns started, needs_permission, missing or error. */
    private fun installApk(path: String): String {
        val ctx = activity ?: appContext ?: return "error"
        return try {
            val file = File(path)
            if (!file.exists()) return "missing"
            if (Build.VERSION.SDK_INT >= 26 && !ctx.packageManager.canRequestPackageInstalls()) {
                val settings = Intent(
                    Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                    Uri.parse("package:" + ctx.packageName)
                )
                settings.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                ctx.startActivity(settings)
                return "needs_permission"
            }
            val uri = FileProvider.getUriForFile(ctx, ctx.packageName + ".kstore.fileprovider", file)
            val intent = Intent(Intent.ACTION_VIEW)
            intent.setDataAndType(uri, "application/vnd.android.package-archive")
            intent.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_ACTIVITY_NEW_TASK)
            ctx.startActivity(intent)
            "started"
        } catch (e: Exception) {
            "error"
        }
    }

    /** Build number of each installed package (packages that are not installed are left out). */
    private fun installedVersions(names: List<String>): Map<String, Long> {
        val ctx = appContext ?: return emptyMap()
        val out = HashMap<String, Long>()
        for (n in names) {
            try {
                val info = ctx.packageManager.getPackageInfo(n, 0)
                out[n] = if (Build.VERSION.SDK_INT >= 28) info.longVersionCode else info.versionCode.toLong()
            } catch (e: Exception) {
                // not installed
            }
        }
        return out
    }

    private fun openApp(pkg: String): Boolean {
        val ctx = activity ?: appContext ?: return false
        return try {
            val intent = ctx.packageManager.getLaunchIntentForPackage(pkg) ?: return false
            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            ctx.startActivity(intent)
            true
        } catch (e: Exception) {
            false
        }
    }
}
