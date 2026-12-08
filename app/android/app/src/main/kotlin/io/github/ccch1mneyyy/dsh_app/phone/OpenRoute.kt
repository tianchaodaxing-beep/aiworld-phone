package io.github.ccch1mneyyy.dsh_app.phone

import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit

/** How one start of an open went out. The token is what the open record writes. */
enum class LaunchVia(val token: String) {
    /**
     * From this app's small window that is on screen: its Context starts OpenRelayActivity, which
     * is in front for a moment and makes the start from there.
     */
    WINDOW("window"),

    /** From the application Context, as before. */
    APP("app"),
}

/**
 * Which way an open's first start takes, and its one re-send.
 *
 * Android lets an app start activities from the background while it has a visible window
 * (developer.android.com/guide/components/activities/secure-bal); a window of the accessibility
 * service counts (BAL_ALLOW_NON_APP_VISIBLE_WINDOW). Some phones add their own rule on top: on
 * Honor, a background process that cold-starts another app is stopped without an error even with
 * such a window, while a start made by an activity in front goes through. So while the small window
 * is on screen and this app is not in front, the start goes through the relay; otherwise as before.
 */
internal object OpenRoute {
    fun first(appInFront: Boolean, windowShown: Boolean): LaunchVia =
        if (!appInFront && windowShown) LaunchVia.WINDOW else LaunchVia.APP

    /**
     * The way of the one re-send after [previous] missed, or null when there is no other way to try
     * (then nothing is sent again).
     */
    fun resend(previous: LaunchVia, appInFront: Boolean, windowShown: Boolean): LaunchVia? = when (previous) {
        LaunchVia.WINDOW -> LaunchVia.APP
        LaunchVia.APP -> if (!appInFront && windowShown) LaunchVia.WINDOW else null
    }
}

/**
 * How one start went out. [via] is the way that made the start; [relayRan] is null when no relay was
 * used, false when a relay was asked for and never came.
 */
internal data class StartOutcome(val ok: Boolean, val via: LaunchVia, val relayRan: Boolean?)

/** One start of an open or a system intent, the given way. */
internal object OpenStart {
    /**
     * A window start hands the Intent to the relay ([relay]). When the relay never came, its ticket
     * is already given up and it will start nothing later, so the start is made from the
     * application Context at once ([fromApp]): an open or an intent is never dropped without a
     * start. A stop during the wait ([stopped]) sends nothing more. A start that throws is not ok.
     */
    fun run(
        via: LaunchVia,
        relay: (() -> OpenRelayDesk.Outcome)?,
        fromApp: () -> Unit,
        stopped: () -> Boolean,
    ): StartOutcome {
        if (via != LaunchVia.WINDOW || relay == null) return startFromApp(fromApp, relayRan = null)
        val outcome = try {
            relay()
        } catch (_: RuntimeException) {
            return StartOutcome(false, LaunchVia.WINDOW, null)
        }
        return when (outcome) {
            OpenRelayDesk.Outcome.RAN -> StartOutcome(true, LaunchVia.WINDOW, true)
            OpenRelayDesk.Outcome.REJECTED -> StartOutcome(false, LaunchVia.WINDOW, true)
            OpenRelayDesk.Outcome.UNRUN ->
                if (stopped()) StartOutcome(true, LaunchVia.WINDOW, false) else startFromApp(fromApp, relayRan = false)
        }
    }

    private fun startFromApp(start: () -> Unit, relayRan: Boolean?): StartOutcome = try {
        start()
        StartOutcome(true, LaunchVia.APP, relayRan)
    } catch (_: RuntimeException) {
        StartOutcome(false, LaunchVia.APP, relayRan)
    }
}

/**
 * Hands one start to the relay activity inside this process.
 *
 * The start never travels in an Intent extra (Android 16 guards Intents carried in extras), and a
 * ticket starts at most once: a relay that comes late, comes twice, or comes for a ticket that was
 * given up starts nothing, so one open can never put two screens up.
 */
internal class OpenRelayDesk<T : Any>(private val clock: () -> Long, private val ttlMs: Long) {
    enum class Outcome {
        /** The relay took the ticket and made the start (or is making it). */
        RAN,
        /** The relay took the ticket and the start threw. */
        REJECTED,
        /** The relay never took the ticket in time; it is given up and will start nothing. */
        UNRUN,
    }

    private enum class State { HELD, TAKEN, STARTED, REJECTED, GIVEN_UP }

    private class Entry<T>(val payload: T, val at: Long) {
        var state = State.HELD
        val reported = CountDownLatch(1)
    }

    private val lock = Any()
    private val entries = HashMap<Long, Entry<T>>()
    private var next = 1L

    fun hold(payload: T): Long = synchronized(lock) {
        val now = clock()
        entries.entries.removeAll { now - it.value.at > ttlMs }
        val id = next++
        entries[id] = Entry(payload, now)
        id
    }

    /** The relay's one take; null when the ticket is unknown, taken, given up or stale. */
    fun take(id: Long): T? = synchronized(lock) {
        val entry = entries[id] ?: return null
        if (entry.state != State.HELD || clock() - entry.at > ttlMs) return null
        entry.state = State.TAKEN
        entry.payload
    }

    /** The relay says whether its start returned ([started]) or threw. */
    fun report(id: Long, started: Boolean) {
        val entry = synchronized(lock) {
            val entry = entries[id]?.takeIf { it.state == State.TAKEN } ?: return
            entry.state = if (started) State.STARTED else State.REJECTED
            entry
        }
        entry.reported.countDown()
    }

    /** Gives the ticket up unless the relay already took it. */
    fun giveUp(id: Long) = synchronized(lock) {
        val entry = entries[id] ?: return@synchronized
        if (entry.state == State.HELD) entry.state = State.GIVEN_UP
        entries.remove(id)
    }

    /**
     * Waits up to [timeoutMs] for the relay's report, then closes the ticket. An interrupt (a stop)
     * ends the wait at once; the ticket is still given up if the relay has not taken it, and the
     * thread keeps its interrupt.
     */
    fun await(id: Long, timeoutMs: Long): Outcome {
        val entry = synchronized(lock) { entries[id] } ?: return Outcome.UNRUN
        try {
            entry.reported.await(timeoutMs, TimeUnit.MILLISECONDS)
        } catch (_: InterruptedException) {
            Thread.currentThread().interrupt()
        }
        return synchronized(lock) {
            entries.remove(id)
            when (entry.state) {
                State.HELD, State.GIVEN_UP -> { entry.state = State.GIVEN_UP; Outcome.UNRUN }
                State.TAKEN, State.STARTED -> Outcome.RAN
                State.REJECTED -> Outcome.REJECTED
            }
        }
    }
}
