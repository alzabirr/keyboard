package com.example.keyboard

import android.Manifest
import android.accessibilityservice.AccessibilityServiceInfo
import android.app.AppOpsManager
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Color
import android.graphics.drawable.ColorDrawable
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import android.view.accessibility.AccessibilityManager
import android.view.inputmethod.InputMethodManager
import com.example.keyboard.bubble.BubbleService
import com.example.keyboard.ime.VoiceKeyboardService
import com.example.keyboard.speech.Language
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private lateinit var channel: MethodChannel
    private var microphoneAnswer: MethodChannel.Result? = null
    private val keyboards get() = getSystemService(InputMethodManager::class.java)
    private val prefs by lazy { Prefs(this) }
    private val main = Handler(Looper.getMainLooper())
    private var overlayWatch: AppOpsManager.OnOpChangedListener? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        showDark(prefs.dark)
    }

    /** What is behind the pages, and what Android shows while the app opens the next time. */
    private fun showDark(dark: Boolean) {
        window.setBackgroundDrawable(ColorDrawable(if (dark) Color.BLACK else Color.WHITE))
        if (Build.VERSION.SDK_INT >= 31) {
            // Setup begins on a dark page.
            splashScreen.setSplashScreenTheme(if (dark || !prefs.setUp) R.style.LaunchDark else R.style.LaunchLight)
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "voice_keyboard")
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "status" -> result.success(status())
                "openKeyboardSettings" -> {
                    startActivity(Intent(Settings.ACTION_INPUT_METHOD_SETTINGS))
                    result.success(null)
                }
                "chooseKeyboard" -> {
                    keyboards.showInputMethodPicker()
                    result.success(null)
                }
                "allowMicrophone" -> allowMicrophone(result)
                "setLanguage" -> {
                    prefs.language = Language.of(call.arguments as? String)
                    result.success(null)
                }
                "setDark" -> {
                    prefs.dark = call.arguments == true
                    showDark(prefs.dark)
                    result.success(null)
                }
                "openOverlaySettings" -> {
                    returnOnceOverlayIsAllowed()
                    startActivity(Intent(Settings.ACTION_MANAGE_OVERLAY_PERMISSION, Uri.fromParts("package", packageName, null)))
                    result.success(null)
                }
                "openBubbleSettings" -> {
                    // Reached only after someone agreed to the explanation.
                    prefs.bubbleAgreed = true
                    prefs.bubble = true
                    startActivity(Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS))
                    result.success(null)
                }
                "finishSetup" -> {
                    prefs.setUp = true
                    showDark(prefs.dark)
                    result.success(null)
                }
                "switchBubble" -> {
                    prefs.bubble = call.arguments == true && prefs.bubbleAgreed
                    BubbleService.update()
                    result.success(null)
                }
                "takePage" -> {
                    result.success(intent?.getStringExtra(PAGE))
                    intent?.removeExtra(PAGE)
                }
                else -> result.notImplemented()
            }
        }
    }

    /** Brings the app back from Android's settings as soon as the switch there is on. */
    private fun returnOnceOverlayIsAllowed() {
        stopWatchingOverlay()
        val watch = AppOpsManager.OnOpChangedListener { _, _ ->
            // A moment to see the switch move, and for Android to store it.
            main.postDelayed({
                if (overlayWatch != null && Settings.canDrawOverlays(this)) {
                    stopWatchingOverlay()
                    startActivity(
                        Intent(this, MainActivity::class.java)
                            .addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP),
                    )
                }
            }, 400)
        }
        overlayWatch = watch
        getSystemService(AppOpsManager::class.java)
            .startWatchingMode(AppOpsManager.OPSTR_SYSTEM_ALERT_WINDOW, packageName, watch)
    }

    private fun stopWatchingOverlay() {
        overlayWatch?.let { getSystemService(AppOpsManager::class.java).stopWatchingMode(it) }
        overlayWatch = null
    }

    override fun onResume() {
        super.onResume()
        stopWatchingOverlay()
    }

    override fun onDestroy() {
        stopWatchingOverlay()
        super.onDestroy()
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        if (intent.hasExtra(PAGE)) channel.invokeMethod("pageWaiting", null)
    }

    private fun status(): Map<String, Any> {
        val selected = VoiceKeyboardService.isChosen(this)
        val allowed = isBubbleAllowed()
        val overlay = Settings.canDrawOverlays(this)
        // Agreed in a version that did not store it separately.
        if (prefs.bubble) prefs.bubbleAgreed = true
        return mapOf(
            "setUp" to prefs.setUp,
            "version" to (packageManager.getPackageInfo(packageName, 0).versionName ?: ""),
            "enabled" to keyboards.enabledInputMethodList.any { it.packageName == packageName },
            "selected" to selected,
            "overlay" to overlay,
            "bubble" to (prefs.bubble && allowed && overlay),
            "bubbleAllowed" to (prefs.bubbleAgreed && allowed),
            "microphone" to hasMicrophone(),
            "language" to prefs.language.code,
            "dark" to prefs.dark,
            "languages" to Language.entries.map {
                mapOf("code" to it.code, "name" to it.englishName, "ownName" to it.ownName)
            },
        )
    }

    private fun isBubbleAllowed() = getSystemService(AccessibilityManager::class.java)
        .getEnabledAccessibilityServiceList(AccessibilityServiceInfo.FEEDBACK_ALL_MASK)
        .any { it.resolveInfo.serviceInfo.packageName == packageName }

    private fun hasMicrophone() = checkSelfPermission(Manifest.permission.RECORD_AUDIO) == PackageManager.PERMISSION_GRANTED

    private fun allowMicrophone(result: MethodChannel.Result) {
        if (hasMicrophone()) return result.success(true)
        if (microphoneAnswer != null) return result.success(false)
        microphoneAnswer = result
        requestPermissions(arrayOf(Manifest.permission.RECORD_AUDIO), MICROPHONE)
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode != MICROPHONE) return
        val granted = hasMicrophone()
        // Android stops asking after two refusals. Its settings page is then the only way.
        if (!granted && permissions.isNotEmpty() && !shouldShowRequestPermissionRationale(Manifest.permission.RECORD_AUDIO)) {
            startActivity(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.fromParts("package", packageName, null)))
        }
        microphoneAnswer?.success(granted)
        microphoneAnswer = null
    }

    companion object {
        const val PAGE = "page"
        private const val MICROPHONE = 1
    }
}
