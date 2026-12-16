package com.nova.games

import android.app.ActivityManager
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Bundle
import android.os.PowerManager
import android.view.Display
import android.view.View
import android.webkit.WebResourceRequest
import android.webkit.WebView
import android.webkit.WebViewClient
import android.widget.FrameLayout
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StandardMessageCodec
import io.flutter.plugin.platform.PlatformView
import io.flutter.plugin.platform.PlatformViewFactory

class MainActivity : FlutterActivity() {
    private val channelName = "com.nova.games/engine"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        flutterEngine.platformViewsController.registry.registerViewFactory(
            "com.nova.games/store-webview",
            StoreWebViewFactory()
        )
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "inspectDevice" -> result.success(inspectDevice())
                    "applyAppProfile" -> {
                        val args = call.arguments as? Map<*, *> ?: emptyMap<Any, Any>()
                        result.success(applyAppProfile(args))
                    }
                    "launchOfficialApp" -> {
                        val args = call.arguments as? Map<*, *> ?: emptyMap<Any, Any>()
                        val packageName = args["packageName"] as? String
                        result.success(packageName?.let { launchPackage(it) } ?: false)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun inspectDevice(): Map<String, Any?> {
        val manager = getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager
        val memory = ActivityManager.MemoryInfo()
        manager.getMemoryInfo(memory)
        val activeDisplay = currentDisplay()
        val refreshRates = try {
            activeDisplay?.supportedModes?.map { it.refreshRate.toDouble() }?.distinct()?.sorted() ?: emptyList()
        } catch (_: Exception) { emptyList<Double>() }
        val availableRamGb = memory.availMem / (1024.0 * 1024.0 * 1024.0)
        val gpuInfo = detectGpu()
        val thermal = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val power = getSystemService(Context.POWER_SERVICE) as PowerManager
            power.currentThermalStatus
        } else -1
        return mapOf(
            "supported" to true,
            "manufacturer" to Build.MANUFACTURER,
            "model" to Build.MODEL,
            "androidVersion" to Build.VERSION.RELEASE,
            "sdk" to Build.VERSION.SDK_INT,
            "ramGb" to (memory.totalMem / (1024.0 * 1024.0 * 1024.0)),
            "availableRamGb" to availableRamGb,
            "cpuCores" to Runtime.getRuntime().availableProcessors(),
            "gpuVendor" to gpuInfo.first,
            "gpuRenderer" to gpuInfo.second,
            "abis" to Build.SUPPORTED_ABIS.toList(),
            "refreshRates" to refreshRates,
            "thermalStatus" to thermal
        )
    }


    private fun detectGpu(): Pair<String, String> {
        var eglDisplay: android.opengl.EGLDisplay? = null
        var eglSurface: android.opengl.EGLSurface? = null
        var eglContext: android.opengl.EGLContext? = null
        return try {
            eglDisplay = android.opengl.EGL14.eglGetDisplay(android.opengl.EGL14.EGL_DEFAULT_DISPLAY)
            val versions = IntArray(2)
            if (eglDisplay == android.opengl.EGL14.EGL_NO_DISPLAY ||
                !android.opengl.EGL14.eglInitialize(eglDisplay, versions, 0, versions, 1))
                return Pair("غير متاح", "غير متاح")
            val configAttrs = intArrayOf(android.opengl.EGL14.EGL_RENDERABLE_TYPE,
                android.opengl.EGL14.EGL_OPENGL_ES2_BIT, android.opengl.EGL14.EGL_NONE)
            val configs = arrayOfNulls<android.opengl.EGLConfig>(1)
            val count = IntArray(1)
            if (!android.opengl.EGL14.eglChooseConfig(eglDisplay, configAttrs, 0, configs, 0, 1, count, 0) || count[0] == 0)
                return Pair("غير متاح", "غير متاح")
            val contextAttrs = intArrayOf(android.opengl.EGL14.EGL_CONTEXT_CLIENT_VERSION, 2, android.opengl.EGL14.EGL_NONE)
            eglContext = android.opengl.EGL14.eglCreateContext(eglDisplay, configs[0],
                android.opengl.EGL14.EGL_NO_CONTEXT, contextAttrs, 0)
            val surfaceAttrs = intArrayOf(android.opengl.EGL14.EGL_WIDTH, 1,
                android.opengl.EGL14.EGL_HEIGHT, 1, android.opengl.EGL14.EGL_NONE)
            eglSurface = android.opengl.EGL14.eglCreatePbufferSurface(eglDisplay, configs[0], surfaceAttrs, 0)
            if (eglContext == android.opengl.EGL14.EGL_NO_CONTEXT ||
                eglSurface == android.opengl.EGL14.EGL_NO_SURFACE ||
                !android.opengl.EGL14.eglMakeCurrent(eglDisplay, eglSurface, eglSurface, eglContext))
                return Pair("غير متاح", "غير متاح")
            Pair(android.opengl.GLES20.glGetString(android.opengl.GLES20.GL_VENDOR) ?: "غير متاح",
                android.opengl.GLES20.glGetString(android.opengl.GLES20.GL_RENDERER) ?: "غير متاح")
        } catch (_: Exception) {
            Pair("غير متاح", "غير متاح")
        } finally {
            try {
                if (eglDisplay != null && eglDisplay != android.opengl.EGL14.EGL_NO_DISPLAY) {
                    if (eglSurface != null && eglSurface != android.opengl.EGL14.EGL_NO_SURFACE)
                        android.opengl.EGL14.eglDestroySurface(eglDisplay, eglSurface)
                    if (eglContext != null && eglContext != android.opengl.EGL14.EGL_NO_CONTEXT)
                        android.opengl.EGL14.eglDestroyContext(eglDisplay, eglContext)
                    android.opengl.EGL14.eglTerminate(eglDisplay)
                }
            } catch (_: Exception) { }
        }
    }

    private fun applyAppProfile(args: Map<*, *>): Map<String, Any> {
        val keepAwake = args["keepScreenOn"] as? Boolean ?: true
        val preferHigh = args["preferHighRefreshRate"] as? Boolean ?: true
        val thermalStatus = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            (getSystemService(Context.POWER_SERVICE) as PowerManager).currentThermalStatus
        } else -1
        // Android thermal status: MODERATE (2) or higher disables the high-refresh preference.
        val thermalProtectionActive = thermalStatus >= PowerManager.THERMAL_STATUS_MODERATE
        val effectivePreferHigh = preferHigh && !thermalProtectionActive
        runOnUiThread {
            window.decorView.keepScreenOn = keepAwake
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M && effectivePreferHigh) {
                try {
                    val activeDisplay = currentDisplay()
                    val bestMode = activeDisplay?.supportedModes?.maxByOrNull { it.refreshRate }
                    if (bestMode != null) {
                        val attrs = window.attributes
                        attrs.preferredDisplayModeId = bestMode.modeId
                        window.attributes = attrs
                    }
                } catch (_: Exception) { }
            }
        }
        return mapOf(
            "applied" to true,
            "keepScreenOn" to keepAwake,
            "preferHighRefreshRate" to effectivePreferHigh,
            "thermalStatus" to thermalStatus,
            "thermalProtectionActive" to thermalProtectionActive,
            "note" to if (thermalProtectionActive) "الحماية الحرارية فعّالة: تم تعطيل تفضيل أعلى تردد شاشة بسبب ارتفاع الحالة الحرارية." else "تم تطبيق إعدادات نافذة NOVA فقط. لا يتم تعديل إعدادات الرسوم داخل ألعاب أخرى."
        )
    }

    @Suppress("DEPRECATION")
    private fun currentDisplay(): Display? {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) display else windowManager.defaultDisplay
    }

    private fun launchPackage(packageName: String): Boolean {
        return try {
            val intent = packageManager.getLaunchIntentForPackage(packageName) ?: return false
            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            startActivity(intent)
            true
        } catch (_: Exception) { false }
    }
}

private class StoreWebViewFactory : PlatformViewFactory(StandardMessageCodec.INSTANCE) {
    override fun create(context: Context, viewId: Int, args: Any?): PlatformView {
        val params = args as? Map<*, *>
        val url = params?.get("url") as? String ?: "https://store.steampowered.com/"
        return NovaStorePlatformView(context, url)
    }
}

private class NovaStorePlatformView(context: Context, initialUrl: String) : PlatformView {
    private val webView = WebView(context).apply {
        settings.javaScriptEnabled = true
        settings.domStorageEnabled = true
        settings.allowFileAccess = false
        settings.allowContentAccess = false
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) settings.safeBrowsingEnabled = true
        webViewClient = object : WebViewClient() {
            override fun shouldOverrideUrlLoading(view: WebView?, request: WebResourceRequest?): Boolean {
                val target = request?.url ?: return true
                return target.scheme != "https"
            }
        }
        loadUrl(initialUrl)
    }
    private val container = FrameLayout(context).apply {
        addView(webView, FrameLayout.LayoutParams(
            FrameLayout.LayoutParams.MATCH_PARENT,
            FrameLayout.LayoutParams.MATCH_PARENT
        ))
    }
    override fun getView(): View = container
    override fun dispose() { webView.destroy() }
}
