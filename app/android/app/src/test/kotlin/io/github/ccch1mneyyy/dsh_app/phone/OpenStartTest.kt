package io.github.ccch1mneyyy.dsh_app.phone

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class OpenStartTest {
    private var appStarts = 0
    private var relayCalls = 0
    private var appThrows = false
    private var stopped = false

    private fun go(via: LaunchVia, relay: (() -> OpenRelayDesk.Outcome)?): StartOutcome = OpenStart.run(
        via = via,
        relay = relay?.let { r -> { relayCalls++; r() } },
        fromApp = { appStarts++; if (appThrows) throw SecurityException("blocked") },
        stopped = { stopped },
    )

    @Test fun anAppStartStartsOnceFromTheApp() {
        val out = go(LaunchVia.APP, relay = { OpenRelayDesk.Outcome.RAN })
        assertEquals(StartOutcome(true, LaunchVia.APP, null), out)
        assertEquals(1, appStarts)
        assertEquals(0, relayCalls)
    }

    @Test fun aWindowStartWithoutAWindowStartsFromTheApp() {
        val out = go(LaunchVia.WINDOW, relay = null)
        assertEquals(StartOutcome(true, LaunchVia.APP, null), out)
        assertEquals(1, appStarts)
    }

    @Test fun aRelayThatRanMakesNoAppStart() {
        val out = go(LaunchVia.WINDOW) { OpenRelayDesk.Outcome.RAN }
        assertEquals(StartOutcome(true, LaunchVia.WINDOW, true), out)
        assertEquals(1, relayCalls)
        assertEquals(0, appStarts)
    }

    @Test fun aRelayThatNeverCameIsStartedFromTheAppAtOnce() {
        val out = go(LaunchVia.WINDOW) { OpenRelayDesk.Outcome.UNRUN }
        assertEquals(StartOutcome(true, LaunchVia.APP, false), out)
        assertEquals(1, relayCalls)
        assertEquals(1, appStarts)
    }

    @Test fun aStopDuringTheRelayWaitSendsNothingMore() {
        stopped = true
        val out = go(LaunchVia.WINDOW) { OpenRelayDesk.Outcome.UNRUN }
        assertEquals(StartOutcome(true, LaunchVia.WINDOW, false), out)
        assertEquals(0, appStarts)
    }

    @Test fun aRelayWhoseStartThrewIsNotOkAndNotSentFromTheApp() {
        val out = go(LaunchVia.WINDOW) { OpenRelayDesk.Outcome.REJECTED }
        assertEquals(StartOutcome(false, LaunchVia.WINDOW, true), out)
        assertEquals(0, appStarts)
    }

    @Test fun aRelayThatCouldNotBeStartedIsNotOkAndNotSentFromTheApp() {
        val out = go(LaunchVia.WINDOW) { throw SecurityException("no relay") }
        assertEquals(StartOutcome(false, LaunchVia.WINDOW, null), out)
        assertEquals(0, appStarts)
    }

    @Test fun anAppStartThatThrowsIsNotOk() {
        appThrows = true
        val out = go(LaunchVia.APP, relay = null)
        assertFalse(out.ok)
        assertEquals(1, appStarts)
    }

    @Test fun aFallbackAppStartThatThrowsIsNotOkAndKeepsTheUnrun() {
        appThrows = true
        val out = go(LaunchVia.WINDOW) { OpenRelayDesk.Outcome.UNRUN }
        assertEquals(StartOutcome(false, LaunchVia.APP, false), out)
        assertTrue(appStarts == 1)
    }
}
