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
    data class Saved(
        val expiresAt: Long, val elapsedExpiry: Long, val clockFloor: Long, val boot: Int,
        val paused: Boolean = false,
        val revoked: Boolean = false,
    )

    class Lease internal constructor(val expiresAt: Long, internal val elapsedExpiry: Long)

    private var saved: Saved = readState() ?: defaultActive(boot)
    private var lease: Lease? = null

    @Synchronized fun current(): Lease? {
        val state = saved
        if (state.revoked || state.expiresAt <= 0L) return null
        if (state.expiresAt == Long.MAX_VALUE) {
            if (!canNotify()) {
                lease = null
                return null
            }
            return lease ?: Lease(Long.MAX_VALUE, Long.MAX_VALUE).also { lease = it }
        }

        val uptime = elapsed()
        val active = lease ?: restoreDeadline(state, uptime) ?: return null
        if (uptime >= active.elapsedExpiry) {
            revoke()
            return null
        }
        if (!canNotify()) {
            lease = null
            return null
        }

        // Remember progress across boots without trusting a wall-clock adjustment during this boot.
        val floor = active.expiresAt - (active.elapsedExpiry - uptime)
        val latest = saved
        if (floor - latest.clockFloor >= CHECKPOINT_MS) {
            val checkpoint = latest.copy(clockFloor = floor)
            if (saveState(checkpoint)) saved = checkpoint
        }
        return active
    }

    private fun restoreDeadline(state: Saved, uptime: Long): Lease? {
        val restored = if (boot >= 0 && state.boot == boot && state.elapsedExpiry != Long.MAX_VALUE) {
            state
        } else {
            val wall = maxOf(clock(), state.clockFloor)
            if (wall >= state.expiresAt) {
                revoke()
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
        private const val CHECKPOINT_MS = 60_000L
        private const val MAX_ROWS = 200

        fun defaultActive(boot: Int): Saved =
            Saved(Long.MAX_VALUE, Long.MAX_VALUE, 0L, boot, paused = false, revoked = false)
    }
}

/**
 * Decodes persisted SharedPreferences fields for both fresh installs and upgrades.
 * - Explicit `revoked=true`, or a legacy `expires=0` written by an older revocation, stays revoked.
 * - Any positive `expires` keeps its saved deadline and pause state intact.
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
): StandingGrant.Saved? = when {
    hasRevoked && revoked -> StandingGrant.REVOKED
    hasExpires && expires > 0L -> StandingGrant.Saved(expires, elapsedExpiry, clockFloor, boot, paused, revoked = false)
    hasExpires -> StandingGrant.REVOKED
    else -> null
}
