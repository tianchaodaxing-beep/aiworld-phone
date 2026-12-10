package io.github.ccch1mneyyy.dsh_app.phone

/** A local grant uses a monotonic deadline within one Android boot. */
internal class StandingGrant(
    private val clock: () -> Long,
    private val elapsed: () -> Long,
    private val boot: Int,
    readState: () -> Saved?,
    private val saveState: (Saved?) -> Boolean,
    private val readAudit: () -> String,
    private val saveAudit: (String) -> Boolean,
    private val onChanged: () -> Unit = {},
    private val canNotify: () -> Boolean = { true },
) {
    /**
     * [expired] marks a timed grant the owner chose in settings that reached its deadline: it stays off
     * until the owner turns it on again. [legacy] marks a timed grant saved before Phase 11: at its
     * deadline it returns to the default non-expiring grant instead.
     */
    data class Saved(
        val expiresAt: Long, val elapsedExpiry: Long, val clockFloor: Long, val boot: Int,
        val paused: Boolean = false,
        val revoked: Boolean = false,
        val expired: Boolean = false,
        val legacy: Boolean = false,
    )

    class Lease internal constructor(val expiresAt: Long, internal val elapsedExpiry: Long)

    /** What settings shows. [active] and [noExpiry] keep their earlier meaning for older callers. */
    data class Status(
        val active: Boolean, val noExpiry: Boolean, val paused: Boolean, val notificationsOff: Boolean,
        val revoked: Boolean, val expired: Boolean, val expiresAt: Long,
    )

    /** Result of an owner-initiated local resume attempt on the phone. */
    enum class ResumeOutcome(val ok: Boolean, val code: String) {
        RESUMED(true, "resumed"),
        NOT_PAUSED(true, "not_paused"),
        LOCKED(false, "locked"),
        NOTIFICATIONS_OFF(false, "notifications_off"),
        NOT_ACTIVE(false, "not_active"),
        SAVE_FAILED(false, "save_failed"),
    }

    private var saved: Saved = readState() ?: defaultActive(boot)
    private var lease: Lease? = null
    private var timedEndedAt = Long.MIN_VALUE

    @Synchronized fun current(): Lease? {
        val active = unexpired() ?: return null
        if (!canNotify()) {
            lease = null
            return null
        }
        if (active.expiresAt == Long.MAX_VALUE) return active

        // Remember progress across boots without trusting a wall-clock adjustment during this boot.
        val floor = active.expiresAt - (active.elapsedExpiry - elapsed())
        val latest = saved
        if (floor - latest.clockFloor >= CHECKPOINT_MS) {
            val checkpoint = latest.copy(clockFloor = floor)
            if (saveState(checkpoint)) saved = checkpoint
        }
        return active
    }

    /** The saved grant after applying its deadline, whether or not notifications can show it. */
    private fun unexpired(): Lease? {
        val state = saved
        if (state.revoked || state.expired || state.expiresAt <= 0L) return null
        if (state.expiresAt == Long.MAX_VALUE) {
            return lease ?: Lease(Long.MAX_VALUE, Long.MAX_VALUE).also { lease = it }
        }
        val uptime = elapsed()
        val active = lease ?: restoreDeadline(state, uptime)
        if (active == null || uptime >= active.elapsedExpiry) {
            if (active != null) expire()
            // A pre-Phase 11 grant comes back as the default; any other timed grant stays off.
            return if (saved.expiresAt == Long.MAX_VALUE && !saved.revoked) unexpired() else null
        }
        return active
    }

    private fun restoreDeadline(state: Saved, uptime: Long): Lease? {
        val restored = if (boot >= 0 && state.boot == boot && state.elapsedExpiry != Long.MAX_VALUE) {
            state
        } else {
            val wall = maxOf(clock(), state.clockFloor)
            if (wall >= state.expiresAt) {
                expire()
                return null
            }
            state.copy(elapsedExpiry = uptime + (state.expiresAt - wall), clockFloor = wall, boot = boot)
                .also {
                    saved = it
                    saveState(it)
                }
        }
        return Lease(restored.expiresAt, restored.elapsedExpiry).also { lease = it }
    }

    /** A timed grant reached its deadline. This is not an owner revocation. */
    private fun expire() {
        val state = saved
        val next = if (state.legacy) defaultActive(boot).copy(paused = state.paused) else EXPIRED
        saved = next
        lease = null
        timedEndedAt = elapsed()
        saveState(next)
        onChanged()
    }

    fun valid(candidate: Lease): Boolean = current() === candidate

    @Synchronized fun isPaused(): Boolean = current() != null && saved.paused

    @Synchronized fun setPaused(paused: Boolean): Boolean {
        if (current() == null) return false
        val state = saved
        if (state.paused == paused) return true
        val next = state.copy(paused = paused)
        // Retain a local pause even if its persistence fails. Resume needs a successful write.
        val persisted = saveState(next)
        if (paused || persisted) {
            saved = next
            onChanged()
        }
        return paused || persisted
    }

    /** Called only from the local confirmation button. An active grant cannot be extended. */
    @Synchronized fun confirmLocally(days: Int): Boolean {
        if (days !in DURATIONS || !canNotify() || current() != null) return false
        val state = if (days == 0) {
            Saved(Long.MAX_VALUE, Long.MAX_VALUE, 0, boot, paused = false, revoked = false)
        } else {
            val now = clock()
            val duration = days * DAY_MS
            Saved(now + duration, elapsed() + duration, now, boot, paused = false, revoked = false)
        }
        if (!saveState(state)) return false
        saved = state
        lease = Lease(state.expiresAt, state.elapsedExpiry)
        onChanged()
        return true
    }

    /**
     * The ongoing notification was removed. The system removes a timed notification at its deadline,
     * and may remove the one shown just before a pre-Phase 11 grant returned to the default: neither is
     * the owner. Any other removal is an owner revocation.
     */
    @Synchronized fun dismissed(deadline: Long): Boolean {
        val now = elapsed()
        if (deadline != Long.MAX_VALUE && now >= deadline - DEADLINE_SLACK_MS) {
            unexpired()
            return true
        }
        if (timedEndedAt != Long.MIN_VALUE && now - timedEndedAt in 0..TIMEOUT_SLACK_MS) return true
        return revoke()
    }

    /** Fail closed in this process even if persisting the revocation fails. */
    @Synchronized fun revoke(): Boolean {
        val changed = !saved.revoked
        saved = REVOKED
        lease = null
        return saveState(REVOKED).also { if (changed) onChanged() }
    }

    @Synchronized fun visibleLease(canNotify: () -> Boolean): Lease? {
        val active = current() ?: return null
        if (canNotify()) return active
        lease = null
        return null
    }

    @Synchronized fun status(): Status {
        val active = current()
        val state = saved
        return Status(
            active = active != null,
            noExpiry = active?.expiresAt == Long.MAX_VALUE,
            paused = active != null && state.paused,
            notificationsOff = !state.revoked && !state.expired && unexpired() != null && !canNotify(),
            revoked = state.revoked,
            expired = state.expired,
            expiresAt = active?.expiresAt ?: 0L,
        )
    }

    /** Project the same decision to the ongoing notification and the settings switch. */
    fun publishStatus(canNotify: Boolean, updateNotification: (Lease?) -> Unit, updateSetting: (Boolean) -> Unit) {
        val active = visibleLease { canNotify }
        updateNotification(active)
        updateSetting(active != null)
    }

    @Synchronized fun record(candidate: Lease, tool: String, packageName: String?, input: Boolean): Boolean {
        if (!valid(candidate)) return false
        val line = Json.write(linkedMapOf(
            "time" to clock(), "tool" to tool, "package" to packageName,
            "reason" to REASON, "input" to if (input) SafetyRules.MASK else null,
        ))
        return saveAudit((rows().takeLast(MAX_ROWS - 1) + line).joinToString("\n"))
    }

    @Synchronized fun recent(): List<String> = rows().takeLast(MAX_ROWS).asReversed()

    private fun rows(): List<String> = readAudit().lineSequence().filter { it.isNotBlank() }.toList()

    companion object {
        val DURATIONS = listOf(0, 1, 7, 30)
        const val DAY_MS = 24 * 60 * 60 * 1000L
        const val REASON = "standing-grant"
        val REVOKED = Saved(0L, 0L, 0L, -1, paused = false, revoked = true)
        val EXPIRED = Saved(0L, 0L, 0L, -1, paused = false, revoked = false, expired = true)
        private const val CHECKPOINT_MS = 60_000L
        private const val DEADLINE_SLACK_MS = 1_000L
        private const val TIMEOUT_SLACK_MS = 60_000L
        private const val MAX_ROWS = 200

        fun defaultActive(boot: Int): Saved =
            Saved(Long.MAX_VALUE, Long.MAX_VALUE, 0L, boot, paused = false, revoked = false)
    }
}

/**
 * Decodes persisted SharedPreferences fields for both fresh installs and upgrades.
 * - Explicit `revoked=true`, or a legacy `expires=0` written by an older revocation, stays revoked.
 * - `expired=true` is a timed grant chosen in settings that reached its deadline; it stays off.
 * - Any positive `expires` keeps its saved deadline and pause state intact. A timed deadline saved
 *   before Phase 11 (no `revoked` key) or already marked `legacyTimed` returns to the default at expiry.
 * - Absent keys (fresh install or an older install that never touched the grant) return null so
 *   [StandingGrant] defaults to active with no expiry.
 */
internal fun readStandingGrantState(
    hasRevoked: Boolean,
    revoked: Boolean,
    hasExpires: Boolean,
    expires: Long,
    elapsedExpiry: Long,
    clockFloor: Long,
    boot: Int,
    paused: Boolean,
    expired: Boolean = false,
    legacyTimed: Boolean = false,
): StandingGrant.Saved? = when {
    hasRevoked && revoked -> StandingGrant.REVOKED
    expired -> StandingGrant.EXPIRED
    hasExpires && expires > 0L -> StandingGrant.Saved(
        expires, elapsedExpiry, clockFloor, boot, paused, revoked = false,
        legacy = expires != Long.MAX_VALUE && (legacyTimed || !hasRevoked),
    )
    hasExpires -> StandingGrant.REVOKED
    else -> null
}

internal object StandingGrantActions {
    const val REVOKE = "io.github.aiworld.phone.REVOKE_STANDING_GRANT"
    const val RESUME = "io.github.aiworld.phone.RESUME_STANDING_GRANT"
    const val EXPIRY = "io.github.aiworld.phone.EXPIRE_STANDING_GRANT"
    const val DISMISS = "io.github.aiworld.phone.DISMISS_STANDING_GRANT"
    const val EXTRA_DEADLINE = "deadline"
}

/**
 * Pure-Kotlin coordinator for owner-initiated local resume from the notification action or settings.
 * Remote / AI link sessions never hold or call this controller, so a pause can only be lifted by
 * the owner on the phone.
 */
internal class StandingGrantResumeController(
    private val grant: StandingGrant,
    private val isLocked: () -> Boolean,
    private val unpauseTask: (Long) -> Boolean,
) {
    private val lock = Any()
    @Volatile private var pausedTaskId: Long? = null

    fun setTaskPaused(taskId: Long, paused: Boolean) {
        synchronized(lock) {
            if (grant.setPaused(paused)) pausedTaskId = taskId.takeIf { paused }
        }
    }

    fun clearPausedTask() {
        synchronized(lock) { pausedTaskId = null }
    }

    fun currentPausedTaskId(): Long? = pausedTaskId

    /**
     * Clears the standing-grant pause directly once unlocked and persisted, then unpauses any
     * previously tracked task. Never clears pause while locked or when persistence fails.
     */
    fun resumeFromOwner(): StandingGrant.ResumeOutcome {
        if (isLocked()) return StandingGrant.ResumeOutcome.LOCKED
        val taskToUnpause: Long?
        synchronized(lock) {
            val status = grant.status()
            if (!status.active) {
                return if (status.notificationsOff) StandingGrant.ResumeOutcome.NOTIFICATIONS_OFF
                else StandingGrant.ResumeOutcome.NOT_ACTIVE
            }
            if (!status.paused) {
                pausedTaskId = null
                return StandingGrant.ResumeOutcome.NOT_PAUSED
            }
            if (!grant.setPaused(false)) {
                return StandingGrant.ResumeOutcome.SAVE_FAILED
            }
            taskToUnpause = pausedTaskId
            pausedTaskId = null
        }
        if (taskToUnpause != null) unpauseTask(taskToUnpause)
        return StandingGrant.ResumeOutcome.RESUMED
    }

    /**
     * The notification's resume action asks for an unlock first, so the tap can arrive while the
     * keyguard is still going away. Repeats [resumeFromOwner] after each delay while the phone still
     * reports locked, and reports one final outcome. A pause is never cleared while locked.
     * Returns the first attempt's outcome.
     */
    fun resumeFromOwnerWhenUnlocked(
        retryDelaysMs: List<Long>,
        schedule: (Long, () -> Unit) -> Unit,
        done: (StandingGrant.ResumeOutcome) -> Unit,
    ): StandingGrant.ResumeOutcome {
        val outcome = resumeFromOwner()
        if (outcome != StandingGrant.ResumeOutcome.LOCKED || retryDelaysMs.isEmpty()) {
            done(outcome)
        } else {
            schedule(retryDelaysMs.first()) { resumeFromOwnerWhenUnlocked(retryDelaysMs.drop(1), schedule, done) }
        }
        return outcome
    }
}

/** Routes [StandingGrantReceiver] broadcast actions to the device handlers. */
internal fun dispatchStandingGrantAction(
    action: String?,
    deadline: Long,
    onRevoke: () -> Boolean,
    onResume: () -> StandingGrant.ResumeOutcome,
    onDismiss: (Long) -> Boolean,
    onRefresh: () -> Unit,
) {
    when (action) {
        StandingGrantActions.REVOKE -> onRevoke()
        StandingGrantActions.RESUME -> onResume()
        StandingGrantActions.DISMISS -> onDismiss(deadline)
        else -> onRefresh()
    }
}
