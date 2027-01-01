package io.github.yildizib.mirrorline

import android.app.*
import android.content.*
import android.content.pm.ServiceInfo
import android.os.*
import io.github.yildizib.mirrorline.voice.CallUiPolicy

/** Maintains the existing paired network connection. Never opens the microphone. */
class PairedService : Service() {
    private var cpu: PowerManager.WakeLock? = null
    override fun onBind(i: Intent?) = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val manager = getSystemService(NotificationManager::class.java)
        manager.createNotificationChannel(NotificationChannel(
            "ml_peer", "Eşleşen telefon", NotificationManager.IMPORTANCE_LOW))
        val launch = PendingIntent.getActivity(this, 52, Intent(this, MainActivity::class.java),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
        val note = Notification.Builder(this, "ml_peer")
            .setSmallIcon(android.R.drawable.sym_call_incoming)
            .setContentTitle("MirrorLine+")
            .setContentText("Eşleşen telefondan arama ve bildirim bekleniyor")
            .setContentIntent(launch).setOngoing(true).setOnlyAlertOnce(true).build()
        startForeground(681034, note, ServiceInfo.FOREGROUND_SERVICE_TYPE_CONNECTED_DEVICE)
        running = true
        if (cpu == null) {
            cpu = getSystemService(PowerManager::class.java).newWakeLock(
                PowerManager.PARTIAL_WAKE_LOCK, "MirrorLine:PairedConnection").apply {
                setReferenceCounted(false)
                acquire()
            }
        }
        MirrorLineEngine.getOrCreate(this)
        return START_STICKY
    }

    override fun onDestroy() {
        running = false
        cpu?.let { if (it.isHeld) it.release() }
        cpu = null
        super.onDestroy()
    }

    companion object {
        private var running = false
        fun setEnabled(c: Context, enabled: Boolean): Boolean {
            if (!CallUiPolicy.handsetSupported(Build.VERSION.SDK_INT)) return false
            val intent = Intent(c, PairedService::class.java)
            return runCatching {
                if (!enabled) {
                    c.stopService(intent)
                } else if (!running) {
                    c.startForegroundService(intent)
                }
                true
            }.getOrDefault(false)
        }
    }
}
