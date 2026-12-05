package io.github.ccch1mneyyy.dsh_app.phone

/** Process-local capability backed by an absolute, device-local expiry. */
internal class StandingGrant(
    private val clock: () -> Long,
    readExpiry: () -> Long,
    private val saveExpiry: (Long, Long) -> Boolean,
    private val readAudit: () -> String,
    private val saveAudit: (String) -> Boolean,
    readClockFloor: () -> Long = { 0 },
    private val elapsed: () -> Long = { 0 },
    readElapsedExpiry: () -> Long = { Long.MAX_VALUE },
) {
    class Lease internal constructor(val expiresAt: Long, internal val elapsedExpiry: Long)

    private var lease = readExpiry().takeIf { it > 0 }?.let { wall ->
        val sinceBoot = if (wall == Long.MAX_VALUE) Long.MAX_VALUE else elapsed() + (wall - clock()).coerceAtLeast(0)
        Lease(wall, minOf(sinceBoot, readElapsedExpiry()))
    }
    private var lastSeen = readClockFloor()

    @Synchronized fun current(): Lease? {
        val active = lease ?: return null
        val now = clock()
        if (now < lastSeen || now >= active.expiresAt || elapsed() >= active.elapsedExpiry) {
            revoke()
            return null
        }
        lastSeen = now
        return active
    }
    fun valid(candidate: Lease): Boolean = current() === candidate

    /** Called only from the local confirmation button. An active grant cannot be extended. */
    @Synchronized fun confirmLocally(days: Int): Boolean {
        if (days !in DURATIONS || current() != null) return false
        val now = clock()
        val expiry = if (days == 0) Long.MAX_VALUE else now + days * DAY_MS
        val elapsedExpiry = if (days == 0) Long.MAX_VALUE else elapsed() + days * DAY_MS
        if (!saveExpiry(expiry, elapsedExpiry)) return false
        lease = Lease(expiry, elapsedExpiry)
        lastSeen = now
        return true
    }

    /** Fail closed in this process even if persisting the revocation fails. */
    @Synchronized fun revoke(): Boolean {
        lease = null
        lastSeen = 0
        return saveExpiry(0, 0)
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
        private const val MAX_ROWS = 200
    }
}
