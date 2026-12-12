package vn.udn.vku.capgo

import android.app.NotificationManager
import android.content.Intent
import android.os.Build
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val notificationManager by lazy { getSystemService(NOTIFICATION_SERVICE) as NotificationManager }
    private val policyState by lazy { getSharedPreferences("pomodoro_policy", MODE_PRIVATE) }
    private val usesAppRule: Boolean
        get() = Build.VERSION.SDK_INT >= 35 && applicationInfo.targetSdkVersion >= 35

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        restoreQuietMode()
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "capgo/pomodoro_policy")
            .setMethodCallHandler { call, result ->
                try {
                    when (call.method) {
                        "hasAccess" -> result.success(notificationManager.isNotificationPolicyAccessGranted)
                        "openSettings" -> {
                            startActivity(Intent(Settings.ACTION_NOTIFICATION_POLICY_ACCESS_SETTINGS))
                            result.success(null)
                        }
                        "setQuiet" -> {
                            if (call.arguments == true) startQuietMode() else stopQuietMode()
                            result.success(null)
                        }
                        else -> result.notImplemented()
                    }
                } catch (_: SecurityException) {
                    result.error("POLICY_ACCESS", "Notification policy access is unavailable", null)
                } catch (_: android.content.ActivityNotFoundException) {
                    result.error("POLICY_SETTINGS", "Notification policy settings are unavailable", null)
                }
            }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        restoreQuietMode()
        super.cleanUpFlutterEngine(flutterEngine)
    }

    private fun restoreQuietMode() {
        try {
            stopQuietMode()
        } catch (_: SecurityException) {
            // Keep the marker so CapGo can retry if access returns.
        }
    }

    private fun startQuietMode() {
        val manager = notificationManager
        if (!manager.isNotificationPolicyAccessGranted || policyState.getBoolean("active", false)) return
        // Older Android versions share a global filter. Leave existing DND in place.
        if (!usesAppRule && manager.currentInterruptionFilter != NotificationManager.INTERRUPTION_FILTER_ALL) return
        val filter = if (usesAppRule) {
            manager.setNotificationPolicy(
                NotificationManager.Policy(
                    NotificationManager.Policy.PRIORITY_CATEGORY_MEDIA or
                        NotificationManager.Policy.PRIORITY_CATEGORY_ALARMS,
                    0,
                    0,
                )
            )
            NotificationManager.INTERRUPTION_FILTER_PRIORITY
        } else {
            NotificationManager.INTERRUPTION_FILTER_ALARMS
        }
        if (!policyState.edit().putBoolean("active", true).commit()) {
            throw IllegalStateException("Cannot save Pomodoro notification policy state")
        }
        manager.setInterruptionFilter(filter)
    }

    private fun stopQuietMode() {
        if (!policyState.getBoolean("active", false)) return
        val manager = notificationManager
        if (!manager.isNotificationPolicyAccessGranted) return
        if (usesAppRule || manager.currentInterruptionFilter == NotificationManager.INTERRUPTION_FILTER_ALARMS) {
            manager.setInterruptionFilter(NotificationManager.INTERRUPTION_FILTER_ALL)
        }
        policyState.edit().remove("active").commit()
    }
}
