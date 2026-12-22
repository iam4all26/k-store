package com.kainuwa.kstore_native

import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/** Saved settings, opening web links, and the app's version number. */
class KstoreNativePlugin : FlutterPlugin, MethodChannel.MethodCallHandler {
    private var channel: MethodChannel? = null
    private var appContext: Context? = null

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
}
