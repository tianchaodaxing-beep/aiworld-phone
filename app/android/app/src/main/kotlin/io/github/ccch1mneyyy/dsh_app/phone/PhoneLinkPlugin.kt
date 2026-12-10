package io.github.ccch1mneyyy.dsh_app.phone

import android.Manifest
import android.app.Activity
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.provider.Settings
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.Executors

/** Owns native lifetimes independently of Dart/UI response latency. No socket listens on Android. */
internal class PhoneLinkPlugin(
    private val app: Context,
    messenger: BinaryMessenger,
    private val control: PhoneControl,
    private val activity: () -> Activity?,
) {
    private val channel = MethodChannel(messenger, "dsh/phone-link")
    private val standing = StandingGrantDevice.get(app)
    private val main = Handler(Looper.getMainLooper())
    private val worker = Executors.newSingleThreadExecutor { r -> Thread(r, "dsh-phone-link").apply { isDaemon = true } }
    private val notifications = app.getSystemService(NotificationManager::class.java)
    private var receiverRegistered = false
    private var current: PhoneLinkSession? = null
    private var expiry: Runnable? = null
    private val receiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) {
            if (control.isLocked() || intent.action == Intent.ACTION_SCREEN_OFF) {
                closeSession()
                channel.invokeMethod("screen", false)
            } else {
                standing.clearResumeError()
                channel.invokeMethod("screen", true)
            }
        }
    }

    init {
        channel.setMethodCallHandler(::handle)
        standing.changed = { _ ->
            current?.refreshGrant()
            channel.invokeMethod("standingChanged", standing.statusMap())
        }
        standing.refresh()
    }

    private fun handle(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "editLinkDenyList", "confirmLinkAppScope" -> {
                val local = activity()
                when {
                    local == null -> result.success(false)
                    call.method == "editLinkDenyList" -> standing.editDenyList(local, control, result::success)
                    else -> standing.confirmScope(local, control, result::success)
                }
            }
            "standingStatus" -> {
                standing.refresh()
                result.success(standing.statusMap())
            }
            "standingResume" -> {
                // Same path as the notification's resume action.
                val outcome = standing.resumeFromNotification(showFeedback = false)
                result.success(mapOf(
                    "ok" to outcome.ok,
                    "reason" to outcome.code,
                    "paused" to standing.grant.isPaused(),
                ))
            }
            "standingConfirm" -> {
                val local = activity()
                if (local == null || control.isLocked()) result.success(false)
                else standing.confirm(local, result::success)
            }
            "standingRevoke" -> result.success(standing.revoke())
            "standingAudit" -> {
                activity()?.let(standing::showAudit)
                result.success(null)
            }
            "enable" -> {
                if (!receiverRegistered) {
                    val filter = IntentFilter().apply {
                        addAction(Intent.ACTION_SCREEN_OFF)
                        addAction(Intent.ACTION_SCREEN_ON)
                        addAction(Intent.ACTION_USER_PRESENT)
                    }
                    if (Build.VERSION.SDK_INT >= 33) app.registerReceiver(receiver, filter, Context.RECEIVER_NOT_EXPORTED)
                    else app.registerReceiver(receiver, filter)
                    receiverRegistered = true
                }
                standing.refresh()
                result.success(!control.isLocked())
            }
            "disable" -> {
                disable()
                result.success(null)
            }
            "notificationPermission" -> {
                val permitted = Build.VERSION.SDK_INT < 33 ||
                    app.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) == PackageManager.PERMISSION_GRANTED
                if (!permitted && Build.VERSION.SDK_INT >= 33) {
                    activity()?.requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 7081)
                } else if (call.argument<Boolean>("settings") == true && !standing.canNotify()) {
                    // Permission is granted but notifications or the grant's channel were turned off.
                    activity()?.startActivity(Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                        .putExtra(Settings.EXTRA_APP_PACKAGE, app.packageName))
                }
                result.success(permitted)
            }
            "status" -> {
                if (receiverRegistered) showStatus(call.argument<String>("label").orEmpty())
                result.success(null)
            }
            "open" -> {
                if (!receiverRegistered || current != null || control.isLocked() || !control.isEnabled()) {
                    result.success(null)
                } else {
                    standing.refresh()
                    val session = PhoneLinkSession(SystemClock::elapsedRealtime, control::phoneLinkWork,
                        control::endPhoneLink, standing.grant, control::phoneLinkMayRenew)
                    current = session
                    result.success(session.id)
                }
            }
            "live" -> {
                standing.available()
                result.success(find(call)?.taskLive(call.argument<String>("task")) == true)
            }
            "close" -> {
                if (current?.id == call.argument<String>("id")) closeSession()
                result.success(null)
            }
            "line" -> line(call, result)
            else -> result.notImplemented()
        }
    }

    private fun find(call: MethodCall): PhoneLinkSession? = current?.takeIf {
        it.id == call.argument<String>("id") && it.live() && !control.isLocked() && control.isEnabled()
    }

    private fun line(call: MethodCall, result: MethodChannel.Result) {
        standing.available()
        val text = call.argument<String>("line")
        val session = find(call)
        if (session == null || text == null || text.length > 1_048_576) {
            result.success(null)
            return
        }
        val request = session.dispatch(text)
        val work = request.work
        if (work == null) {
            result.success(mapOf("line" to request.line, "update" to false))
            return
        }
        val task = checkNotNull(request.task)
        if (request.first) {
            expiry?.let(main::removeCallbacks)
            expiry = Runnable {
                if (current === session && session.expire(task)) {
                    closeSession()
                    channel.invokeMethod("expired", session.id)
                }
            }.also { main.postDelayed(it, PhoneLinkSession.MAX_TASK_MS) }
        }
        worker.execute {
            val reply = try { work.run() } catch (_: Exception) {
                McpServer.error(request.requestId, -32000, "Phone task failed")
            }
            main.post {
                // Closing a channel never commits a delayed reply or update handoff to a successor.
                if (current !== session || !session.live()) {
                    result.success(null)
                } else if (!session.taskLive(task.id)) {
                    result.success(mapOf("line" to McpServer.error(request.requestId, -32000,
                        "Phone task ended. Observe the screen before issuing a new action; do not replay this call."),
                        "update" to false))
                } else {
                    session.finish(task)
                    val accepted = request.update && reply != null &&
                        (Json.parse(reply) as? Map<*, *>)?.let { (it["result"] as? Map<*, *>)?.get("isError") == false } == true
                    result.success(mapOf("line" to reply, "update" to accepted, "task" to task.id))
                }
            }
        }
    }

    private fun showStatus(label: String) {
        if (label.isBlank() || !notifications.areNotificationsEnabled()) return
        val title = "AIWorld · SSH"
        if (Build.VERSION.SDK_INT >= 26) {
            notifications.createNotificationChannel(NotificationChannel(CHANNEL, title, NotificationManager.IMPORTANCE_LOW))
        }
        val launch = app.packageManager.getLaunchIntentForPackage(app.packageName)
        val intent = launch?.let {
            PendingIntent.getActivity(app, 0, it, PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
        }
        @Suppress("DEPRECATION")
        val builder = if (Build.VERSION.SDK_INT >= 26) Notification.Builder(app, CHANNEL) else Notification.Builder(app)
        val notification = builder.setSmallIcon(android.R.drawable.stat_sys_upload)
            .setContentTitle(title).setContentText(label).setContentIntent(intent)
            .setOngoing(true).setOnlyAlertOnce(true).setShowWhen(false).build()
        notifications.notify(NOTIFICATION_ID, notification)
    }

    private fun closeSession() {
        expiry?.let(main::removeCallbacks)
        expiry = null
        val original = current
        current = null
        original?.close()
    }

    private fun disable() {
        closeSession()
        if (receiverRegistered) app.unregisterReceiver(receiver)
        receiverRegistered = false
        notifications.cancel(NOTIFICATION_ID)
    }

    fun close() {
        disable()
        standing.changed = null
        channel.setMethodCallHandler(null)
        worker.shutdown()
    }

    companion object {
        private const val CHANNEL = "aiworld_phone_link"
        private const val NOTIFICATION_ID = 73221
    }
}
