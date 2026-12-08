package io.github.ccch1mneyyy.dsh_app.phone

import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicReference
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class OpenRouteTest {
    @Test fun withTheSmallWindowShownTheFirstStartGoesThroughIt() {
        assertEquals(LaunchVia.WINDOW, OpenRoute.first(appInFront = false, windowShown = true))
    }

    @Test fun withoutTheSmallWindowTheFirstStartIsAsBefore() {
        assertEquals(LaunchVia.APP, OpenRoute.first(appInFront = false, windowShown = false))
    }

    @Test fun withTheAppInFrontTheFirstStartIsAsBefore() {
        assertEquals(LaunchVia.APP, OpenRoute.first(appInFront = true, windowShown = true))
    }

    @Test fun aMissedWindowStartIsSentAgainFromTheApp() {
        assertEquals(LaunchVia.APP, OpenRoute.resend(LaunchVia.WINDOW, appInFront = false, windowShown = true))
        assertEquals(LaunchVia.APP, OpenRoute.resend(LaunchVia.WINDOW, appInFront = false, windowShown = false))
    }

    @Test fun aMissedAppStartIsSentAgainThroughAWindowOnlyWhenOneIsShown() {
        assertEquals(LaunchVia.WINDOW, OpenRoute.resend(LaunchVia.APP, appInFront = false, windowShown = true))
        assertNull(OpenRoute.resend(LaunchVia.APP, appInFront = false, windowShown = false))
        assertNull(OpenRoute.resend(LaunchVia.APP, appInFront = true, windowShown = true))
    }

    @Test fun theTokensAreTheOnesTheRecordWrites() {
        assertEquals("window", LaunchVia.WINDOW.token)
        assertEquals("app", LaunchVia.APP.token)
    }
}

class OpenRelayDeskTest {
    private var now = 0L
    private val desk = OpenRelayDesk<String>({ now }, ttlMs = 5_000L)

    @Test fun aTicketIsTakenOnceAndReportsThatItRan() {
        val id = desk.hold("open calculator")
        assertEquals("open calculator", desk.take(id))
        assertNull(desk.take(id))
        desk.report(id, started = true)
        assertEquals(OpenRelayDesk.Outcome.RAN, desk.await(id, 0))
    }

    @Test fun aStartThatThrowsIsReportedAsRejected() {
        val id = desk.hold("open calculator")
        desk.take(id)
        desk.report(id, started = false)
        assertEquals(OpenRelayDesk.Outcome.REJECTED, desk.await(id, 0))
    }

    @Test fun aRelayThatNeverComesIsGivenUpAndALateOneStartsNothing() {
        val id = desk.hold("open calculator")
        assertEquals(OpenRelayDesk.Outcome.UNRUN, desk.await(id, 10))
        assertNull(desk.take(id))
    }

    @Test fun aRelayThatTookItsTicketCountsAsRanEvenBeforeItReports() {
        val id = desk.hold("open calculator")
        desk.take(id)
        assertEquals(OpenRelayDesk.Outcome.RAN, desk.await(id, 10))
    }

    @Test fun aStaleTicketStartsNothing() {
        val id = desk.hold("open calculator")
        now += 5_001L
        assertNull(desk.take(id))
    }

    @Test fun aGivenUpTicketStartsNothing() {
        val id = desk.hold("open calculator")
        desk.giveUp(id)
        assertNull(desk.take(id))
        assertEquals(OpenRelayDesk.Outcome.UNRUN, desk.await(id, 0))
    }

    @Test fun anUnknownTicketStartsNothing() {
        assertNull(desk.take(42L))
        desk.hold("open calculator")
        assertNull(desk.take(0L))
    }

    @Test fun eachTicketCarriesOnlyItsOwnStart() {
        val first = desk.hold("first")
        val second = desk.hold("second")
        assertEquals("second", desk.take(second))
        assertEquals("first", desk.take(first))
    }

    @Test fun theWaitEndsAsSoonAsTheRelayReports() {
        val id = desk.hold("open calculator")
        val outcome = AtomicReference<OpenRelayDesk.Outcome>()
        val done = CountDownLatch(1)
        val waiter = Thread { outcome.set(desk.await(id, 10_000)); done.countDown() }
        waiter.start()
        desk.take(id)
        desk.report(id, started = true)
        assertTrue(done.await(5, TimeUnit.SECONDS))
        assertEquals(OpenRelayDesk.Outcome.RAN, outcome.get())
    }

    @Test fun aStopDuringTheWaitGivesTheTicketUpAndKeepsTheInterrupt() {
        val id = desk.hold("open calculator")
        val outcome = AtomicReference<OpenRelayDesk.Outcome>()
        val interrupted = AtomicReference<Boolean>()
        val waiter = Thread {
            Thread.currentThread().interrupt()
            outcome.set(desk.await(id, 10_000))
            interrupted.set(Thread.currentThread().isInterrupted)
        }
        waiter.start()
        waiter.join(5_000)
        assertEquals(OpenRelayDesk.Outcome.UNRUN, outcome.get())
        assertEquals(true, interrupted.get())
        assertNull(desk.take(id))
    }
}
