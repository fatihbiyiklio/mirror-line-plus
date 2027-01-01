package io.github.yildizib.mirrorline

import android.Manifest
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.ConnectivityManager
import android.net.LinkProperties
import android.net.Network
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.telecom.TelecomManager
import android.telephony.SmsManager
import androidx.core.content.ContextCompat
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import io.github.yildizib.mirrorline.voice.Voice
import io.github.yildizib.mirrorline.voice.Desktop
import io.github.yildizib.mirrorline.voice.Hotspot
import java.lang.ref.WeakReference
import java.net.Inet4Address

/**
 * Owns the "io.github.yildizib.mirrorline/telephony" MethodChannel and its
 * handler, wired to the shared engine (see MirrorLineEngine) instead of to
 * any single Activity instance.
 *
 * Previously this lived entirely inside MainActivity, which meant native
 * call/SMS events (and Dart's ability to start/stop the foreground
 * service) silently stopped working whenever the process was restarted
 * without the user reopening the app -- e.g. Android restarting a killed
 * foreground service via START_STICKY. Almost everything here only needs
 * a Context, not a live Activity; the one exception (requesting runtime
 * permissions) is routed through whichever MainActivity is currently
 * resumed, if any.
 */
object MirrorLineChannel {
    const val CHANNEL_NAME = "io.github.yildizib.mirrorline/telephony"
    const val TELEPHONY_PERMISSIONS_REQUEST_CODE = 1001

    var channel: MethodChannel? = null
        private set

    private var activityRef: WeakReference<MainActivity>? = null

    private var connectivityManager: ConnectivityManager? = null
    private var networkCallback: ConnectivityManager.NetworkCallback? = null
    private var lastReportedIp: String? = null
    // Set when the default network is lost (e.g. an AP roam with a brief
    // full disconnect, or a router reboot on the same subnet). Lets the
    // next "back online" check report a change even if the IP came back
    // identical -- without this the Dart side would wait out the full 90s
    // heartbeat timeout before re-discovering the peer, the "2 minutes of
    // silence" this callback exists to avoid.
    private var wasOffline = false
    private val networkHandler = Handler(Looper.getMainLooper())
    private var pendingNetworkChange: Runnable? = null

    // Android can fire several onLinkPropertiesChanged callbacks in quick
    // succession for one real network transition (address assigned, then
    // DNS servers updated, etc.) -- this coalesces them into one Dart event.
    private const val NETWORK_CHANGE_DEBOUNCE_MS = 300L

    private val requiredPermissions = buildList {
        add(Manifest.permission.READ_PHONE_STATE)
        add(Manifest.permission.READ_CALL_LOG)
        add(Manifest.permission.ANSWER_PHONE_CALLS)
        add(Manifest.permission.RECEIVE_SMS)
        add(Manifest.permission.SEND_SMS)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            add(Manifest.permission.FOREGROUND_SERVICE_PHONE_CALL)
        }
    }.toTypedArray()


    fun setActivity(activity: MainActivity?) {
        activityRef = if (activity != null) WeakReference(activity) else null
        Voice.setForeground(activity != null)
    }

    fun attach(context: Context, engine: FlutterEngine) {
        if (channel != null) return
        val appContext = context.applicationContext
        val methodChannel = MethodChannel(engine.dartExecutor.binaryMessenger, CHANNEL_NAME)
        channel = methodChannel
        Voice.init(appContext, methodChannel)
        Desktop.init(appContext, methodChannel)

        methodChannel.setMethodCallHandler { call, result ->
            when (call.method) {
                "iosRun" -> { Desktop.ios.run(call.argument<String>("binding").orEmpty()); result.success(true) }
                "iosWake" -> result.success(Desktop.ios.setWake(call.argument<String>("enabled") == "true"))
                "iosWakeTest" -> result.success(Desktop.ios.testWake())
                "iosStatus" -> result.success(Desktop.ios.status())
                "iosPair" -> result.success(Desktop.ios.pair(call.argument<String>("access")?.toIntOrNull() ?: 0))
                "iosApprove" -> result.success(Desktop.ios.approve(call.argument<String>("proof").orEmpty()))
                "iosAccess" -> result.success(Desktop.ios.setAccess(call.argument<String>("access")?.toIntOrNull() ?: -1))
                "iosForget" -> { Desktop.ios.forget(); result.success(true) }
                "iosCancel" -> { Desktop.ios.cancel(); result.success(true) }
                "deskRun" -> {
                    Desktop.run(call.argument<String>("binding").orEmpty())
                    result.success(true)
                }
                "deskStatus" -> result.success(Desktop.status())
                "deskAccess" -> result.success(Desktop.setAccess(call.argument<String>("access")?.toIntOrNull() ?: -1))
                "deskPair" -> result.success(Desktop.pair(call.argument<String>("access")?.toIntOrNull() ?: 0))
                "deskForget" -> { Desktop.forget(); result.success(true) }
                "deskCancel" -> { Desktop.cancel(); result.success(true) }
                "deskSend" -> result.success(Desktop.send(
                    call.argument<String>("type").orEmpty(),call.argument<String>("payload").orEmpty()))
                "deskCurrent" -> result.success(Desktop.current(call.argument<String>("sid").orEmpty()))
                "deskHistory" -> Desktop.history(call.argument<String>("sid").orEmpty(),
                    call.argument<String>("type").orEmpty(),call.argument<String>("payload").orEmpty(), result)
                "deskAccept" -> result.success(Desktop.accept(
                    call.argument<String>("sid").orEmpty(),call.argument<String>("id").orEmpty(),
                    call.argument<String>("tag").orEmpty()))
                "startListening", "startService" -> {
                    ensureAndStart(appContext)
                    result.success(null)
                }
                "stopListening", "stopService" -> {
                    stopMirrorService(appContext)
                    result.success(null)
                }
                "rejectCall" -> result.success(rejectCall(appContext))
                "answerCellular" -> result.success(answerCellular(appContext))
                "voiceAuthorize" -> Voice.authorize(result)
                "setupStatus" -> result.success(Setup.status(appContext, call.argument<String>("role") == "source"))
                "setupOpen" -> result.success(Setup.open(appContext, call.argument<String>("page").orEmpty()))
                "voiceStandby" -> result.success(PairedService.setEnabled(
                    appContext, call.argument<String>("enabled") == "true"))
                "voiceAuthorized" -> result.success(Voice.authorized())
                "voiceWatch" -> result.success(Voice.watchService(call.argument<String>("enabled") == "true" || Desktop.ios.voiceEnabled()))
                "voiceIncoming" -> result.success(Voice.incoming(
                    call.argument<String>("id").orEmpty(),
                    call.argument<String>("title").orEmpty(),
                    call.argument<String>("notificationId")?.toIntOrNull() ?: 0
                ))
                "voiceAnswer" -> result.success(Voice.openAnswer(call.argument<String>("id").orEmpty()))
                "voiceFullScreen" -> result.success(Voice.openFullScreenSettings())
                "voiceConnect" -> result.success(Voice.connect(
                    call.argument<String>("id").orEmpty(),
                    call.argument<String>("offer").orEmpty(),
                    call.argument<String>("sharedOnly")=="true",
                    call.argument<String>("controlPeer").orEmpty()
                ))
                "voiceStatus" -> {
                    Voice.status(call.argument<String>("id").orEmpty(), call.argument<String>("status").orEmpty())
                    result.success(true)
                }
                "voiceReset" -> { Voice.reset(); result.success(true) }
                "replyToNotification" -> result.success(
                    MirrorLineNotificationListener.reply(
                        call.argument<String>("packageName").orEmpty(),
                        call.argument<String>("token").orEmpty(),
                        call.argument<String>("text").orEmpty()
                    )
                )
                "openSoundChannel" -> result.success(
                    openSoundChannel(appContext, call.argument<String>("id").orEmpty())
                )
                "sendSms" -> {
                    val address = call.argument<String>("address") ?: ""
                    val body = call.argument<String>("body") ?: ""
                    try {
                        sendSms(appContext, address, body)
                        result.success(null)
                    } catch (e: Exception) {
                        result.error("SMS_SEND_FAILED", e.message, null)
                    }
                }
                "getLocalIp" -> result.success(getLocalIp(appContext))
                "getWifiRoute" -> result.success(getWifiRoute(appContext))
                "isNotificationListenerEnabled" -> result.success(isNotificationListenerEnabled(appContext))
                "openNotificationListenerSettings" -> {
                    openNotificationListenerSettings(appContext)
                    result.success(null)
                }
                "hasKnownAutoStartSettings" -> result.success(OemAutoStart.hasKnownScreen())
                "openAutoStartSettings" -> {
                    OemAutoStart.open(appContext)
                    result.success(null)
                }
                "hasKnownBatterySaverSettings" -> result.success(OemAutoStart.hasKnownBatterySaverScreen())
                "openBatterySaverSettings" -> {
                    OemAutoStart.openBatterySaver(appContext)
                    result.success(null)
                }
                "resolveContactName" -> {
                    val number = call.argument<String>("number") ?: ""
                    result.success(ContactResolver.resolveName(appContext, number))
                }
                "getInstalledApps" -> result.success(InstalledAppsResolver.list(appContext))
                "getAppIcon" -> {
                    val packageName = call.argument<String>("packageName") ?: ""
                    result.success(InstalledAppsResolver.iconBytes(appContext, packageName))
                }
                else -> result.notImplemented()
            }
        }

        registerNetworkCallback(appContext)
    }

    /**
     * Detects network changes that connectivity-type monitoring on the Dart
     * side (see ConnectivityService) can't see -- e.g. roaming from one WiFi
     * network to another, where the transport stays "wifi" throughout but
     * the IP/subnet changes. onLinkPropertiesChanged fires on exactly that.
     *
     * Registered once, role-agnostically, from attach() rather than tied to
     * MirrorLineService's lifecycle: that service only ever runs on the
     * 'source' device, but it's 'main' that dials out and most needs to
     * react quickly to having roamed (see ConnectionNotifier._maybeRunFallbackScan,
     * "only Main ever dials out"). attach() runs for both roles whenever the
     * shared, process-lifetime FlutterEngine is created, and -- like the
     * channel itself -- is never torn down for the life of the process, so
     * the callback's lifetime matches.
     */
    private fun registerNetworkCallback(context: Context) {
        if (networkCallback != null) return
        try {
            val cm = context.getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
            connectivityManager = cm
            val callback = object : ConnectivityManager.NetworkCallback() {
                override fun onLinkPropertiesChanged(network: Network, linkProperties: LinkProperties) {
                    scheduleNetworkChangeCheck(context)
                }

                override fun onAvailable(network: Network) {
                    scheduleNetworkChangeCheck(context)
                }

                override fun onLost(network: Network) {
                    wasOffline = true
                    scheduleNetworkChangeCheck(context)
                }
            }
            networkCallback = callback
            cm.registerDefaultNetworkCallback(callback)
        } catch (_: Exception) {
            // Best-effort: if this fails, the app falls back to the
            // slower connectivity-type-change + heartbeat-timeout path.
        }
    }

    // NetworkCallback methods don't run on the main thread unless an
    // Executor/Handler is passed to registerDefaultNetworkCallback -- same
    // reason MirrorLineService.enrichFromCallLogThenNotify posts back
    // through a Handler(Looper.getMainLooper()) before touching the
    // MethodChannel.
    private fun scheduleNetworkChangeCheck(context: Context) {
        pendingNetworkChange?.let { networkHandler.removeCallbacks(it) }
        val check = Runnable {
            val ip = getLocalIp(context)
            // Native-side dedup: only notify Dart when the IP actually
            // changed, so a flapping link doesn't spam the channel. The one
            // exception is recovering from a full link loss (wasOffline):
            // the Dart side must re-discover the peer even when the address
            // came back identical, or it would sit silent until the 90s
            // heartbeat timeout fires.
            if (ip != null && (ip != lastReportedIp || wasOffline)) {
                lastReportedIp = ip
                wasOffline = false
                try {
                    channel?.invokeMethod("onNetworkChanged", mapOf("localIp" to ip))
                } catch (_: Exception) {
                }
            }
        }
        pendingNetworkChange = check
        networkHandler.postDelayed(check, NETWORK_CHANGE_DEBOUNCE_MS)
    }

    /** Called by MainActivity.onRequestPermissionsResult once granted. */
    fun onPermissionsGranted() {
        activityRef?.get()?.let { startMirrorService(it) }
    }

    fun hasAllPermissions(context: Context): Boolean = requiredPermissions.all {
        ContextCompat.checkSelfPermission(context, it) == PackageManager.PERMISSION_GRANTED
    }

    private fun ensureAndStart(context: Context) {
        if (hasAllPermissions(context)) {
            startMirrorService(context)
            return
        }
        // Only the visible setup screen requests missing permissions.
    }

    private fun startMirrorService(context: Context) {
        val intent = Intent(context, MirrorLineService::class.java)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            context.startForegroundService(intent)
        } else {
            context.startService(intent)
        }
    }

    private fun stopMirrorService(context: Context) {
        context.stopService(Intent(context, MirrorLineService::class.java))
    }


    private fun sendSms(context: Context, address: String, body: String) {
        if (ContextCompat.checkSelfPermission(context, Manifest.permission.SEND_SMS)
            != PackageManager.PERMISSION_GRANTED
        ) {
            throw SecurityException("SEND_SMS permission not granted")
        }
        if (address.isEmpty()) {
            throw IllegalArgumentException("Recipient address is empty")
        }

        val smsManager = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            context.getSystemService(SmsManager::class.java)
        } else {
            @Suppress("DEPRECATION")
            SmsManager.getDefault()
        }

        val parts = smsManager.divideMessage(body)
        if (parts != null && parts.size > 1) {
            smsManager.sendMultipartTextMessage(address, null, parts, null, null)
        } else {
            smsManager.sendTextMessage(address, null, body, null, null)
        }
    }

    private fun openSoundChannel(context: Context, id: String): Boolean {
        if (Build.VERSION.SDK_INT < 26 || id !in setOf("ml_calls", "ml_sms", "ml_messages")) return false
        return runCatching {
            val intent = Intent(android.provider.Settings.ACTION_CHANNEL_NOTIFICATION_SETTINGS)
                .putExtra(android.provider.Settings.EXTRA_APP_PACKAGE, context.packageName)
                .putExtra(android.provider.Settings.EXTRA_CHANNEL_ID, id)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            context.startActivity(intent)
            true
        }.getOrDefault(false)
    }

    // This controls Telecom on the SIM phone. It never redirects the audio.
    @Suppress("DEPRECATION")
    private fun answerCellular(context: Context): Boolean {
        if (Build.VERSION.SDK_INT < 26 ||
            ContextCompat.checkSelfPermission(context, Manifest.permission.ANSWER_PHONE_CALLS)
                != PackageManager.PERMISSION_GRANTED) return false
        return runCatching {
            val phone = context.getSystemService(android.telephony.TelephonyManager::class.java)
            if (phone.callState != android.telephony.TelephonyManager.CALL_STATE_RINGING) return false
            context.getSystemService(TelecomManager::class.java)
                .acceptRingingCall(android.telecom.VideoProfile.STATE_AUDIO_ONLY)
            true
        }.getOrDefault(false)
    }

    private fun rejectCall(context: Context): Boolean {
        if (runCatching { context.getSystemService(android.telephony.TelephonyManager::class.java).callState }
                .getOrNull() != android.telephony.TelephonyManager.CALL_STATE_RINGING) return false
        if (ContextCompat.checkSelfPermission(context, Manifest.permission.ANSWER_PHONE_CALLS)
            != PackageManager.PERMISSION_GRANTED
        ) {
            return false
        }
        return try {
            val telecomManager = context.getSystemService(TelecomManager::class.java)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                telecomManager.endCall()
            } else {
                rejectCallViaReflection(context)
            }
            true
        } catch (e: Exception) {
            false
        }
    }

    private fun rejectCallViaReflection(context: Context): Boolean {
        return try {
            val telephonyService = context.getSystemService(Context.TELEPHONY_SERVICE)
            val getITelephony = telephonyService.javaClass.getMethod("getITelephony")
            getITelephony.isAccessible = true
            val telephony = getITelephony.invoke(telephonyService)
            telephony.javaClass.getMethod("endCall").invoke(telephony)
            true
        } catch (e: Exception) {
            false
        }
    }

    // Only the local Wi-Fi default route can lead to a phone hosting the AP.
    // A hotspot can carry local traffic even without validated Internet.
    private fun getWifiRoute(context: Context): Map<String, String>? {
        val cm = context.getSystemService(ConnectivityManager::class.java) ?: return null
        try {
            for (network in cm.allNetworks) {
                val caps = cm.getNetworkCapabilities(network) ?: continue
                if (!caps.hasTransport(android.net.NetworkCapabilities.TRANSPORT_WIFI) ||
                    caps.hasTransport(android.net.NetworkCapabilities.TRANSPORT_VPN)) continue
                val link = cm.getLinkProperties(network) ?: continue
                val gateway = link.routes.firstOrNull {
                    it.isDefaultRoute && it.gateway is Inet4Address && it.gateway?.isSiteLocalAddress == true
                }?.gateway?.hostAddress ?: continue
                val local = link.linkAddresses.firstOrNull {
                    it.address is Inet4Address && it.address.isSiteLocalAddress
                } ?: continue
                return mapOf("local" to (local.address.hostAddress ?: continue),
                    "gateway" to gateway, "prefix" to local.prefixLength.toString())
            }
        } catch (_: SecurityException) {
            // The existing peer discovery paths remain available.
        }
        return null
    }

    // Prefer a downstream AP over the SIM's mobile data address.
    private fun getLocalIp(context: Context): String? {
        return try {
            val cm = context.getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
            Hotspot.local(cm, null)?.hostAddress?.let { return it }

            fun ipOf(props: android.net.LinkProperties?): String? =
                props?.linkAddresses
                    ?.mapNotNull { it.address }
                    ?.filter { it is Inet4Address && !it.isLoopbackAddress }
                    ?.map { it.hostAddress }
                    ?.firstOrNull()

            // 1) Prefer a validated WiFi network.
            cm.allNetworks.forEach { network ->
                val caps = cm.getNetworkCapabilities(network) ?: return@forEach
                if (caps.hasTransport(android.net.NetworkCapabilities.TRANSPORT_WIFI) &&
                    !caps.hasTransport(android.net.NetworkCapabilities.TRANSPORT_VPN)
                ) {
                    val ip = ipOf(cm.getLinkProperties(network))
                    if (ip != null) return ip
                }
            }

            // 2) Fall back to the active network.
            ipOf(cm.getLinkProperties(cm.activeNetwork ?: return null))
        } catch (e: Exception) {
            null
        }
    }

    private fun isNotificationListenerEnabled(context: Context): Boolean {
        val flat = android.provider.Settings.Secure.getString(
            context.contentResolver,
            "enabled_notification_listeners"
        ) ?: return false
        val componentName = android.content.ComponentName(context, MirrorLineNotificationListener::class.java)
        val expected = componentName.flattenToString()
        return flat.split(":").any { it == expected }
    }

    private fun openNotificationListenerSettings(context: Context) {
        val intent = Intent(android.provider.Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS)
        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        context.startActivity(intent)
    }
}
