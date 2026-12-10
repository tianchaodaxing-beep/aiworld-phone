package io.github.ccch1mneyyy.dsh_app.phone

import android.app.Activity
import android.app.AlarmManager
import android.app.AlertDialog
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.provider.Settings
import android.view.MotionEvent
import android.view.WindowManager
import android.widget.LinearLayout
import android.widget.RadioButton
import android.widget.RadioGroup
import android.widget.TextView
import android.widget.Toast
import io.github.ccch1mneyyy.dsh_app.R
import io.github.ccch1mneyyy.dsh_app.i18n.AppStrings
import java.text.DateFormat
import java.util.Date

/** Owns local consent and the notification actions for an existing grant. */
internal class StandingGrantDevice private constructor(private val app: Context) {
    private val preferences = app.getSharedPreferences("phone_standing_grant", Context.MODE_PRIVATE)
    private val notifications = app.getSystemService(NotificationManager::class.java)
    private val alarms = app.getSystemService(AlarmManager::class.java)
    private val bootCount = Settings.Global.getInt(app.contentResolver, Settings.Global.BOOT_COUNT, -1)
    private val main = Handler(Looper.getMainLooper())
    val grant = StandingGrant(
        System::currentTimeMillis, SystemClock::elapsedRealtime, bootCount,
        readState = {
            readStandingGrantState(
                hasRevoked = preferences.contains("revoked"),
                revoked = preferences.getBoolean("revoked", false),
                hasExpires = preferences.contains("expires"),
                expires = preferences.getLong("expires", 0),
                elapsedExpiry = preferences.getLong("elapsedExpiry", Long.MAX_VALUE),
                clockFloor = preferences.getLong("clockFloor", 0),
                boot = preferences.getInt("expiryBoot", -1),
                paused = preferences.getBoolean("paused", false),
                expired = preferences.getBoolean("expired", false),
                legacyTimed = preferences.getBoolean("legacyTimed", false),
            )
        },
        saveState = { state ->
            val active = state?.takeUnless { it.revoked || it.expired }
            preferences.edit()
                .putBoolean("revoked", state == null || state.revoked)
                .putBoolean("expired", state?.expired == true && !state.revoked)
                .putBoolean("legacyTimed", active?.legacy == true)
                .putLong("expires", active?.expiresAt ?: 0)
                .putLong("clockFloor", active?.clockFloor ?: 0)
                .putLong("elapsedExpiry", active?.elapsedExpiry ?: 0)
                .putInt("expiryBoot", active?.boot ?: -1)
                .putBoolean("paused", active?.paused == true)
                .commit()
        },
        readAudit = { preferences.getString("audit", "").orEmpty() },
        saveAudit = { preferences.edit().putString("audit", it).commit() },
        onChanged = { main.post { refresh() } },
        canNotify = ::canNotify,
    )
    private val expiryIntent = action(EXPIRY, 1)
    private val resumeController = StandingGrantResumeController(
        grant = grant,
        isLocked = { PhoneControl.get(app).isLocked() },
        unpauseTask = { taskId -> PhoneControl.get(app).pauseTask(taskId, false) },
    )
    @Volatile private var lastResumeFailure: StandingGrant.ResumeOutcome? = null
    var changed: ((Boolean) -> Unit)? = null
    private var confirmation: AlertDialog? = null

    fun confirm(activity: Activity, complete: (Boolean) -> Unit) {
        if (confirmation != null || activity.isFinishing || activity.isDestroyed || !activity.hasWindowFocus()) {
            complete(false)
            return
        }
        ensureChannel()
        if (!canNotify()) {
            AlertDialog.Builder(activity)
                .setMessage(s(R.string.standing_grant_needs_notifications))
                .setPositiveButton(android.R.string.ok, null).show()
            complete(false)
            return
        }
        var days = 0
        var enabled = false
        val question = TextView(activity).apply { text = s(R.string.standing_grant_description) }
        val options = RadioGroup(activity).apply {
            for (value in StandingGrant.DURATIONS) {
                addView(RadioButton(activity).apply {
                    id = android.view.View.generateViewId()
                    tag = value
                    text = if (value == 0) s(R.string.standing_grant_no_expiry)
                        else AppStrings.get(app, R.string.standing_grant_days, value)
                })
            }
            check(getChildAt(0).id)
            setOnCheckedChangeListener { group, checked ->
                days = group.findViewById<RadioButton>(checked)?.tag as? Int ?: 0
            }
        }
        val content = LinearLayout(activity).apply {
            orientation = LinearLayout.VERTICAL
            val space = (24 * resources.displayMetrics.density).toInt()
            setPadding(space, space / 2, space, 0)
            addView(question)
            addView(options)
        }
        val scroll = android.widget.ScrollView(activity).apply { addView(content) }
        val dialog = AlertDialog.Builder(activity)
            .setTitle(s(R.string.standing_grant_title)).setView(scroll)
            .setNegativeButton(android.R.string.cancel, null)
            .setPositiveButton(R.string.standing_grant_enable, null).create()
        confirmation = dialog
        dialog.setOnDismissListener {
            confirmation = null
            complete(enabled)
        }
        dialog.show()
        val button = dialog.getButton(AlertDialog.BUTTON_POSITIVE)
        button.text = s(R.string.standing_grant_enable)
        button.filterTouchesWhenObscured = true
        button.setOnTouchListener { _, event ->
            Build.VERSION.SDK_INT >= 29 && event.flags and MotionEvent.FLAG_WINDOW_IS_PARTIALLY_OBSCURED != 0
        }
        button.setOnClickListener {
            if (dialog.window?.decorView?.hasWindowFocus() != true || !canNotify()) return@setOnClickListener
            enabled = grant.confirmLocally(days)
            dialog.dismiss()
        }
    }

    fun editDenyList(activity: Activity, control: PhoneControl, complete: (Boolean) -> Unit) {
        if (!canShow(activity, control)) return complete(false)
        val shown = control.policies().denyPackages
        val apps = control.system().apps().filterNot {
            it.packageName in SafetyRules.FIXED_DENY_PACKAGES || it.packageName == SafetyRules.OWN_PACKAGE ||
                SafetyRules.isSystemPackage(it.packageName)
        }.distinctBy { it.packageName }.sortedBy { it.label }
        val selected = shown.toMutableSet()
        val options = apps.map { it.label }.toTypedArray()
        val checked = apps.map { it.packageName in selected }.toBooleanArray()
        val dialog = AlertDialog.Builder(activity)
            .setTitle(s(R.string.phone_link_deny_list))
            .setMultiChoiceItems(options, checked) { _, index, on ->
                val pkg = apps[index].packageName
                if (on) selected.add(pkg) else selected.remove(pkg)
            }
            .setNegativeButton(android.R.string.cancel, null)
            .setPositiveButton(R.string.phone_link_save_deny_list, null)
            .create()
        showScopeDialog(dialog, control, complete) { control.saveLinkDenySelection(shown, selected.toList()) }
    }

    fun confirmScope(activity: Activity, control: PhoneControl, complete: (Boolean) -> Unit) {
        if (!canShow(activity, control)) return complete(false)
        val shown = control.policies().denyPackages
        fun labels(packages: Iterable<String>) = packages.map { control.label(it) ?: it }.sorted().joinToString("\n")
        val builder = AlertDialog.Builder(activity).setTitle(s(R.string.phone_link_confirm_scope))
        // An empty personal list is allowed (one tap opens every app outside the built-in blocks).
        val personal = if (shown.isEmpty()) s(R.string.phone_link_scope_empty) else labels(shown)
        val text = AppStrings.get(app, R.string.phone_link_scope_summary,
            personal, labels(SafetyRules.FIXED_DENY_PACKAGES))
        val dialog = builder.setMessage(text).setNegativeButton(android.R.string.cancel, null)
            .setPositiveButton(R.string.phone_link_enable_scope, null).create()
        showScopeDialog(dialog, control, complete) { control.confirmLinkScope(shown) }
    }

    private fun canShow(activity: Activity, control: PhoneControl): Boolean =
        confirmation == null && !activity.isFinishing && !activity.isDestroyed && activity.hasWindowFocus() && !control.isLocked()

    private fun showScopeDialog(
        dialog: AlertDialog,
        control: PhoneControl,
        complete: (Boolean) -> Unit,
        accept: () -> Boolean,
    ) {
        var saved = false
        confirmation = dialog
        dialog.setOnDismissListener {
            confirmation = null
            complete(saved)
        }
        dialog.window?.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
        dialog.show()
        dialog.getButton(AlertDialog.BUTTON_POSITIVE).apply {
            filterTouchesWhenObscured = true
            setOnTouchListener { _, event ->
                Build.VERSION.SDK_INT >= 29 && event.flags and MotionEvent.FLAG_WINDOW_IS_PARTIALLY_OBSCURED != 0
            }
            setOnClickListener {
                if (dialog.window?.decorView?.hasWindowFocus() != true || control.isLocked()) return@setOnClickListener
                saved = accept()
                dialog.dismiss()
            }
        }
    }

    fun showAudit(activity: Activity) {
        val date = DateFormat.getDateTimeInstance(DateFormat.SHORT, DateFormat.MEDIUM)
        val rows = grant.recent().mapNotNull { line ->
            val row = Json.parse(line) as? Map<*, *> ?: return@mapNotNull null
            val time = row["time"] as? Number ?: return@mapNotNull null
            listOfNotNull(date.format(Date(time.toLong())), row["tool"], row["package"] ?: "—",
                row["reason"], row["input"]).joinToString(" · ")
        }
        AlertDialog.Builder(activity).setTitle(s(R.string.standing_grant_audit))
            .setItems(rows.ifEmpty { listOf(s(R.string.standing_grant_audit_empty)) }.toTypedArray(), null)
            .setPositiveButton(android.R.string.ok, null).show()
    }

    fun revoke(): Boolean = grant.revoke()

    fun dismissed(deadline: Long): Boolean = grant.dismissed(deadline)

    fun revokeOnUserStop() {
        if (grant.current() != null) grant.revoke()
    }

    fun setTaskPaused(taskId: Long, paused: Boolean) {
        if (!paused) lastResumeFailure = null
        resumeController.setTaskPaused(taskId, paused)
    }

    fun clearResumeError() {
        if (lastResumeFailure != null) {
            lastResumeFailure = null
            refresh()
        }
    }

    /** Settings: one owner resume, answered at once. */
    fun resumeFromNotification(showFeedback: Boolean = true): StandingGrant.ResumeOutcome =
        resumeController.resumeFromOwner().also { reportResume(it, showFeedback) }

    /**
     * Notification action: the same owner resume. From Android 12 the action requires an unlock
     * before it is sent, so a tap from the lock screen gets a few seconds for the keyguard to go
     * away. Older versions send it without an unlock, so they keep a single attempt: a tap on a
     * locked phone is refused and never lifted by a later unlock. [finished] runs once.
     */
    fun resumeFromNotificationAction(finished: () -> Unit): StandingGrant.ResumeOutcome =
        resumeController.resumeFromOwnerWhenUnlocked(
            if (Build.VERSION.SDK_INT >= 31) NOTIFICATION_RESUME_RETRY_MS else emptyList(),
            schedule = { delay, retry -> main.postDelayed(retry, delay) },
        ) { outcome ->
            try {
                reportResume(outcome, showFeedback = true)
            } finally {
                finished()
            }
        }

    private fun reportResume(outcome: StandingGrant.ResumeOutcome, showFeedback: Boolean) {
        val message = resumeFailureMessage(outcome)
        lastResumeFailure = outcome.takeIf { showFeedback && message != null && grant.isPaused() }
        refresh()
        if (showFeedback && message != null) {
            main.post { Toast.makeText(app, message, Toast.LENGTH_LONG).show() }
        }
    }

    private fun resumeFailureMessage(outcome: StandingGrant.ResumeOutcome): String? = when (outcome) {
        StandingGrant.ResumeOutcome.RESUMED, StandingGrant.ResumeOutcome.NOT_PAUSED -> null
        StandingGrant.ResumeOutcome.LOCKED -> s(R.string.standing_grant_resume_locked)
        StandingGrant.ResumeOutcome.NOTIFICATIONS_OFF -> s(R.string.standing_grant_resume_notifications_off)
        StandingGrant.ResumeOutcome.NOT_ACTIVE -> s(R.string.standing_grant_resume_not_active)
        StandingGrant.ResumeOutcome.SAVE_FAILED -> s(R.string.standing_grant_resume_save_failed)
    }

    fun activeLease(): StandingGrant.Lease? = grant.visibleLease(::canNotify)

    fun available(): Boolean = activeLease() != null

    fun noExpiry(): Boolean = activeLease()?.expiresAt == Long.MAX_VALUE

    /** `active` and `noExpiry` keep their earlier meaning; the rest lets settings tell the states apart. */
    fun statusMap(): Map<String, Any> {
        val status = grant.status()
        return mapOf(
            "active" to status.active, "noExpiry" to status.noExpiry, "paused" to status.paused,
            "notificationsOff" to status.notificationsOff, "revoked" to status.revoked,
            "expired" to status.expired, "expiresAt" to status.expiresAt,
        )
    }

    fun refresh() {
        grant.publishStatus(canNotify(), ::updateNotification) { changed?.invoke(it) }
    }

    private fun updateNotification(active: StandingGrant.Lease?) {
        if (active == null) {
            resumeController.clearPausedTask()
            lastResumeFailure = null
            notifications.cancel(NOTIFICATION_ID)
            alarms.cancel(expiryIntent)
            return
        }

        ensureChannel()
        val paused = grant.isPaused()
        // "Unlock first" goes stale once the phone is unlocked, even when settings is not open.
        val staleLocked = lastResumeFailure == StandingGrant.ResumeOutcome.LOCKED && !PhoneControl.get(app).isLocked()
        if (!paused || staleLocked) lastResumeFailure = null
        val resumeError = lastResumeFailure?.let(::resumeFailureMessage)
        val builder = Notification.Builder(app, CHANNEL)
            .setSmallIcon(android.R.drawable.ic_lock_idle_lock)
            .setContentTitle(s(R.string.standing_grant_active))
            .setOngoing(true).setOnlyAlertOnce(true).setShowWhen(false)
            .setVisibility(Notification.VISIBILITY_PRIVATE)
            .setDeleteIntent(dismissIntent(active))
            .addAction(Notification.Action.Builder(null, s(R.string.standing_grant_revoke), action(REVOKE, 0)).build())
        if (paused) {
            val resume = Notification.Action.Builder(null, s(R.string.standing_grant_resume), action(RESUME, 2))
            if (Build.VERSION.SDK_INT >= 31) resume.setAuthenticationRequired(true)
            val pausedText = resumeError?.let { "${s(R.string.standing_grant_paused)} · $it" }
                ?: s(R.string.standing_grant_paused)
            builder.setContentText(pausedText).addAction(resume.build())
            if (resumeError != null) builder.setStyle(Notification.BigTextStyle().bigText(pausedText))
        } else if (active.expiresAt == Long.MAX_VALUE) {
            builder.setContentText(s(R.string.standing_grant_default_summary))
        } else {
            val formatted = DateFormat.getDateTimeInstance(DateFormat.SHORT, DateFormat.SHORT)
                .format(Date(active.expiresAt))
            builder.setContentText(AppStrings.get(app, R.string.standing_grant_timed_summary, formatted))
        }
        if (active.expiresAt != Long.MAX_VALUE) {
            val remaining = (active.elapsedExpiry - SystemClock.elapsedRealtime()).coerceAtLeast(1)
            builder.setTimeoutAfter(remaining)
            alarms.setAndAllowWhileIdle(AlarmManager.ELAPSED_REALTIME_WAKEUP, active.elapsedExpiry, expiryIntent)
        }
        notifications.notify(NOTIFICATION_ID, builder.build())
    }

    fun canNotify(): Boolean {
        if (notifications.getNotificationChannel(CHANNEL) == null) ensureChannel()
        return notifications.areNotificationsEnabled() &&
            notifications.getNotificationChannel(CHANNEL)?.let { it.importance != NotificationManager.IMPORTANCE_NONE } == true
    }

    private fun ensureChannel() = notifications.createNotificationChannel(
        NotificationChannel(CHANNEL, s(R.string.standing_grant_title), NotificationManager.IMPORTANCE_LOW),
    )

    private fun action(name: String, request: Int): PendingIntent = PendingIntent.getBroadcast(
        app, request, Intent(app, StandingGrantReceiver::class.java).setAction(name),
        PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
    )

    /** Swiping the notification away still revokes; the system's removal at a timed deadline does not. */
    private fun dismissIntent(active: StandingGrant.Lease): PendingIntent {
        val timed = active.expiresAt != Long.MAX_VALUE
        val intent = Intent(app, StandingGrantReceiver::class.java).setAction(DISMISS)
            .putExtra(EXTRA_DEADLINE, if (timed) active.elapsedExpiry else Long.MAX_VALUE)
        return PendingIntent.getBroadcast(app, if (timed) 3 else 4, intent,
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
    }

    private fun s(id: Int): String = AppStrings.get(app, id)

    companion object {
        private const val CHANNEL = "aiworld_standing_grant"
        private const val NOTIFICATION_ID = 73222
        const val REVOKE = StandingGrantActions.REVOKE
        const val RESUME = StandingGrantActions.RESUME
        private const val EXPIRY = StandingGrantActions.EXPIRY
        const val DISMISS = StandingGrantActions.DISMISS
        const val EXTRA_DEADLINE = StandingGrantActions.EXTRA_DEADLINE
        /** About 4 s in all, inside a receiver's goAsync window. */
        private val NOTIFICATION_RESUME_RETRY_MS = listOf(300L, 500L, 700L, 1000L, 1500L)

        @Volatile private var instance: StandingGrantDevice? = null
        fun get(context: Context): StandingGrantDevice = instance ?: synchronized(this) {
            instance ?: StandingGrantDevice(context.applicationContext).also { instance = it }
        }
    }
}

class StandingGrantReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val device = StandingGrantDevice.get(context)
        dispatchStandingGrantAction(
            action = intent.action,
            deadline = intent.getLongExtra(StandingGrantDevice.EXTRA_DEADLINE, Long.MAX_VALUE),
            onRevoke = device::revoke,
            onResume = {
                val pending = goAsync()
                device.resumeFromNotificationAction { pending.finish() }
            },
            onDismiss = device::dismissed,
            onRefresh = device::refresh,
        )
    }
}
