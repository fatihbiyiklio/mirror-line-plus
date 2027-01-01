package io.github.yildizib.mirrorline

import android.Manifest.permission
import android.app.AlarmManager
import android.app.NotificationManager
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import androidx.core.content.ContextCompat
import io.github.yildizib.mirrorline.voice.Voice
import rikka.shizuku.Shizuku

/** Read-only audit. Every request or settings jump requires a separate user tap. */
internal object Setup {
    private const val manager = "moe.shizuku.privileged.api"

    fun status(context: Context, source: Boolean): Map<String, Boolean> = buildMap {
        fun granted(vararg names: String) = names.all {
            ContextCompat.checkSelfPermission(context, it) == PackageManager.PERMISSION_GRANTED
        }
        val sdk = Build.VERSION.SDK_INT
        val notifications = context.getSystemService(NotificationManager::class.java)
        put("alerts", (sdk < 33 || granted(permission.POST_NOTIFICATIONS)) && notifications.areNotificationsEnabled())
        if (sdk >= 37) put("lan", granted("android.permission.ACCESS_LOCAL_NETWORK"))
        put("battery", context.getSystemService(PowerManager::class.java)
            .isIgnoringBatteryOptimizations(context.packageName))
        if (sdk >= 31) put("alarms", context.getSystemService(AlarmManager::class.java).canScheduleExactAlarms())
        val xiaomi = listOf(Build.MANUFACTURER, Build.BRAND).any {
            it.lowercase() in setOf("xiaomi", "redmi", "poco")
        }
        if (xiaomi) put("miui", true) // manufacturer hint, not permission status
        if (source) {
            put("voicePlatform", Voice.sourcePlatformSupported(context))
            if (Voice.legacySourcePlatform(context)) put("voiceLegacy", true)
            put("phone", granted(permission.READ_PHONE_STATE, permission.READ_CALL_LOG, permission.ANSWER_PHONE_CALLS))
            put("sms", granted(permission.RECEIVE_SMS, permission.SEND_SMS, permission.READ_SMS))
            put("contacts", granted(permission.READ_CONTACTS))
            if (get("voicePlatform") == true) {
                put("installed", runCatching { context.packageManager.getPackageInfo(manager,0) }.isSuccess)
                if (sdk >= 33 && get("installed")==true) {
                    val pm=context.packageManager
                    put("boot", runCatching {
                        val info=pm.getPackageInfo(manager,0)
                        val receivers=pm.queryBroadcastReceivers(
                            Intent(Intent.ACTION_BOOT_COMPLETED).setPackage(manager),0)
                        info.longVersionCode>=1086L &&
                            receivers.any { it.activityInfo.name.endsWith(".BootCompleteReceiver") } &&
                            pm.checkPermission("android.permission.WRITE_SECURE_SETTINGS",manager)==PackageManager.PERMISSION_GRANTED
                    }.getOrDefault(false))
                }
                put("running", runCatching { Shizuku.pingBinder() }.getOrDefault(false))
                put("grant", Voice.authorized())
                if (get("grant") == true) put("voiceAudioPermission", Voice.sourceAudioPermissionGranted())
            }
        } else {
            put("mic", granted(permission.RECORD_AUDIO))
            put("camera", granted(permission.CAMERA))
            if (sdk >= 34) put("full", notifications.canUseFullScreenIntent())
            // Create the channel before auditing so a first install can open its settings.
            Voice.ensureCallChannel(context)
            val channel = notifications.getNotificationChannel("ml_calls")
            put("ring", channel != null && channel.importance >= NotificationManager.IMPORTANCE_HIGH)
        }
    }

    fun open(context: Context, page: String): Boolean {
        val pkg = Uri.parse("package:" + context.packageName)
        return try {
            val intent = when(page) {
                "dev" -> Intent(Settings.ACTION_APPLICATION_DEVELOPMENT_SETTINGS)
                "about" -> Intent(Settings.ACTION_DEVICE_INFO_SETTINGS)
                "shizuku" -> context.packageManager.getLaunchIntentForPackage(manager)
                    ?: Intent(Intent.ACTION_VIEW, Uri.parse("https://shizuku.rikka.app/download/"))
                "alarms" -> Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM, pkg)
                "miui" -> Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, pkg)
                "ring" -> Intent(Settings.ACTION_CHANNEL_NOTIFICATION_SETTINGS)
                    .putExtra(Settings.EXTRA_APP_PACKAGE, context.packageName)
                    .putExtra(Settings.EXTRA_CHANNEL_ID, "ml_calls")
                else -> return false
            }
            context.startActivity(intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
            true
        } catch (_: RuntimeException) { false }
    }
}
