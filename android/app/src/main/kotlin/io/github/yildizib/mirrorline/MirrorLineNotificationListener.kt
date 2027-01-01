package io.github.yildizib.mirrorline

import android.app.Notification
import android.app.RemoteInput
import android.content.Intent
import android.os.Build
import android.os.Bundle
import java.lang.ref.WeakReference
import java.util.UUID
import android.content.pm.PackageManager
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import android.util.Log

class MirrorLineNotificationListener : NotificationListenerService() {
    // Listener callbacks and Flutter method calls run on the main thread.
    // Neither the PendingIntent nor the RemoteInput ever leaves this phone.
    private data class Target(val key: String, val pkg: String, val token: String,
                              val fingerprint: String, val action: Notification.Action)
    private val targets = mutableMapOf<String, Target>()

    companion object {
        private var listener: WeakReference<MirrorLineNotificationListener>? = null
        fun reply(pkg: String, token: String, text: String): Boolean =
            listener?.get()?.dispatchReply(pkg, token, text) ?: false
    }

    override fun onListenerConnected() {
        super.onListenerConnected()
        listener = WeakReference(this)
    }

    override fun onListenerDisconnected() {
        if (listener?.get() === this) listener = null
        targets.clear()
        lastContentByKey.clear()
        super.onListenerDisconnected()
    }

    private fun replyAction(sbn: StatusBarNotification): Notification.Action? {
        if (sbn.notification.category == Notification.CATEGORY_CALL) return null
        return sbn.notification.actions?.firstOrNull { action ->
            val intent = action.actionIntent
            intent != null && intent.creatorPackage == sbn.packageName &&
                (Build.VERSION.SDK_INT < 31 || !intent.isImmutable) &&
                ((Build.VERSION.SDK_INT >= 28 &&
                    action.semanticAction == Notification.Action.SEMANTIC_ACTION_REPLY) ||
                    (sbn.notification.category == Notification.CATEGORY_MESSAGE &&
                     (Build.VERSION.SDK_INT < 28 ||
                      action.semanticAction == Notification.Action.SEMANTIC_ACTION_NONE))) &&
                action.remoteInputs?.count { it.allowFreeFormInput } == 1
        }
    }

    private fun dispatchReply(pkg: String, token: String, text: String): Boolean {
        if (text.isBlank() || text.length > 2000) return false
        val target = targets.values.firstOrNull { it.pkg == pkg && it.token == token } ?: return false
        return runCatching {
            val active = getActiveNotifications(arrayOf(target.key))?.singleOrNull() ?: return false
            if (active.packageName != pkg || active.key != target.key) return false
            val extras = active.notification.extras
            val title = extras.getCharSequence(Notification.EXTRA_TITLE)?.toString().orEmpty()
            val body = extras.getCharSequence(Notification.EXTRA_BIG_TEXT)?.toString().orEmpty()
                .ifEmpty { extras.getCharSequence(Notification.EXTRA_TEXT)?.toString().orEmpty() }
            if ("${title.length}:$title$body" != target.fingerprint) return false
            val action = replyAction(active) ?: return false
            if (action.actionIntent != target.action.actionIntent) return false
            if (Build.VERSION.SDK_INT >= 31 && action.isAuthenticationRequired &&
                getSystemService(android.app.KeyguardManager::class.java).isDeviceLocked) return false
            val input = action.remoteInputs.single { it.allowFreeFormInput }
            val data = Intent()
            val results = Bundle().apply { putCharSequence(input.resultKey, text) }
            RemoteInput.addResultsToIntent(arrayOf(input), data, results)
            targets.remove(target.key)
            action.actionIntent.send(this, 0, data)
            true
        }.getOrDefault(false)
    }

    private fun expire(key: String) {
        val previous = targets.remove(key) ?: return
        MirrorLineChannel.channel?.invokeMethod("onNotificationRemoved",
            mapOf("token" to previous.token))
    }

    // Android reposts the *same* logical notification repeatedly (preview
    // text tweaks, summary + child updates, etc.), each time with a fresh
    // postTime. Keying purely off postTime (the old behaviour) meant every
    // repost became a brand-new mirrored notification on the other phone.
    // sbn.key stays stable for the life of one logical notification, and
    // remembering the last content sent per key lets identical reposts be
    // skipped instead of duplicated.
    private val lastContentByKey = HashMap<String, String>()

    override fun onNotificationPosted(sbn: StatusBarNotification?) {
        if (sbn == null) return
        val packageName = sbn.packageName ?: "unknown"
        if (packageName == this.packageName) return

        // The default Phone/Dialer and SMS/Messages apps' own notifications
        // describe the exact same call/SMS events MirrorLineService already
        // reports through its dedicated, contact-resolved telephony bridge.
        // Mirroring them too would show every call and text twice.
        if (DefaultAppResolver.isDefaultDialerOrSms(this, packageName)) return

        // Grouped notifications (most messaging apps) post both a "summary"
        // (e.g. generic "3 new messages") and separate notifications for
        // each actual message. Mirroring both doubles up for what the user
        // perceives as one event; the summary carries no information the
        // individual notifications don't already have, so skip it.
        if (sbn.notification.flags and Notification.FLAG_GROUP_SUMMARY != 0) return

        val extras = sbn.notification.extras

        val title = extras.getCharSequence(Notification.EXTRA_TITLE)?.toString().orEmpty()
        val text = extras.getCharSequence(Notification.EXTRA_TEXT)?.toString() ?: ""
        val bigText = extras.getCharSequence(Notification.EXTRA_BIG_TEXT)?.toString() ?: ""
        val body = if (bigText.isNotEmpty()) bigText else text
        if (title.isEmpty() && body.isEmpty()) {
            expire(sbn.key)
            lastContentByKey.remove(sbn.key)
            return
        }

        val contentFingerprint = "${title.length}:$title$body"
        val action = replyAction(sbn)
        val previous = targets[sbn.key]
        if (lastContentByKey[sbn.key] == contentFingerprint &&
            previous?.action?.actionIntent == action?.actionIntent) return
        expire(sbn.key)
        val token = action?.let {
            val id = UUID.randomUUID().toString()
            targets[sbn.key] = Target(sbn.key, packageName, id, contentFingerprint, it)
            id
        }
        lastContentByKey[sbn.key] = contentFingerprint

        val payload = mapOf(
            "packageName" to packageName,
            "appName" to AppLabelResolver.resolveLabel(this, packageName),
            "title" to title,
            "text" to body,
            "timestamp" to sbn.postTime,
            "id" to sbn.key,
            "replyToken" to token
        )

        MirrorLineChannel.channel?.invokeMethod("onNotification", payload)
    }

    override fun onNotificationRemoved(sbn: StatusBarNotification?) {
        if (sbn == null) return
        val packageName = sbn.packageName ?: "unknown"
        if (packageName == this.packageName) return
        // Revoke only the action. Keep the mirrored history.
        expire(sbn.key)
        lastContentByKey.remove(sbn.key)
    }
}

/** Resolves a package name to the app's user-facing label, e.g. "WhatsApp"
 *  instead of "com.whatsapp", so mirrored notifications read naturally. */
object AppLabelResolver {
    fun resolveLabel(context: android.content.Context, packageName: String): String {
        return try {
            val pm = context.packageManager
            val appInfo = pm.getApplicationInfo(packageName, PackageManager.GET_META_DATA)
            pm.getApplicationLabel(appInfo).toString()
        } catch (e: Exception) {
            Log.w("MirrorLine", "Failed to resolve app label for $packageName: ${e.message}")
            packageName
        }
    }
}

/** Identifies the device's current default dialer/SMS apps, so their
 *  notifications can be excluded from generic mirroring (queried fresh each
 *  time rather than cached, since the user can change either default). */
object DefaultAppResolver {
    fun isDefaultDialerOrSms(context: android.content.Context, packageName: String): Boolean {
        return try {
            val telecomManager = context.getSystemService(android.telecom.TelecomManager::class.java)
            val defaultDialer = telecomManager?.defaultDialerPackage
            val defaultSms = android.provider.Telephony.Sms.getDefaultSmsPackage(context)
            packageName == defaultDialer || packageName == defaultSms
        } catch (e: Exception) {
            Log.w("MirrorLine", "Failed to resolve default dialer/SMS app: ${e.message}")
            false
        }
    }
}
