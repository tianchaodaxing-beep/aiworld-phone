package io.github.ccch1mneyyy.dsh_app.phone

import org.junit.Assert.*
import org.junit.Test

class StandingGrantTest {

    @Test fun expiredGrantCannotReturnAfterClockRollbackAndRestart() {
        var now = 1000L
        var stored = 0L
        fun grant() = StandingGrant({ now }, { stored }, { value, _ -> stored = value; true }, { "" }, { true })
        val original = grant()
        assertTrue(original.confirmLocally(1))
        now += StandingGrant.DAY_MS
        assertNull(original.current())
        assertEquals(0L, stored)
        now -= StandingGrant.DAY_MS
        assertNull(original.current())
        assertNull(grant().current())
    }

    @Test fun movingClockBackWhileActiveRevokesTheGrant() {
        var now = 2000L
        var stored = 0L
        val grant = StandingGrant({ now }, { stored }, { value, _ -> stored = value; true }, { "" }, { true })
        assertTrue(grant.confirmLocally(0))
        now = 5000L
        assertNotNull(grant.current())
        now = 3000L
        assertNull(grant.current())
        assertEquals(0L, stored)
    }

    @Test fun restoredClockFloorRejectsAClockRewoundBeforeTheLastRecordedUse() {
        var stored = Long.MAX_VALUE
        val grant = StandingGrant({ 1000L }, { stored }, { value, _ -> stored = value; true }, { "" }, { true }, { 2000L })
        assertNull(grant.current())
        assertEquals(0L, stored)
    }

    @Test fun sameBootElapsedDeadlineCannotBeExtendedByChangingWallTime() {
        var wall = 1000L
        var elapsed = 10L
        var expiry = 0L
        var elapsedExpiry = Long.MAX_VALUE
        fun storedGrant() = StandingGrant({ wall }, { expiry }, { until, monotonic ->
            expiry = until
            elapsedExpiry = monotonic
            true
        }, { "" }, { true }, elapsed = { elapsed }, readElapsedExpiry = { elapsedExpiry })

        assertTrue(storedGrant().confirmLocally(1))
        elapsed += StandingGrant.DAY_MS
        // Wall time is past confirmation but has been moved back below the deadline.
        wall += 500L
        assertNull(storedGrant().current())
        assertEquals(0L, expiry)
    }

    private var now = 123L
    private var expiry = 0L
    private var audit = ""
    private fun store() = StandingGrant({ now }, { expiry }, { value, _ -> expiry = value; true },
        { audit }, { audit = it; true })

    @Test fun defaultsOffAndLocalConfirmationCanOnlySetSupportedDurations() {
        val grant = store()
        assertNull(grant.current())
        assertFalse(grant.confirmLocally(2))
        assertNull(grant.current())
        assertTrue(grant.confirmLocally(0))
        assertFalse(grant.confirmLocally(30))
        assertEquals(Long.MAX_VALUE, store().current()?.expiresAt)
        assertTrue(grant.revoke())
        assertNull(store().current())
    }

    @Test fun theAbsoluteExpirySurvivesRecreationAndTurnsOffAtTheDeadline() {
        for (days in listOf(1, 7, 30)) {
            expiry = 0
            val grant = store()
            assertTrue(grant.confirmLocally(days))
            now += days * StandingGrant.DAY_MS - 1
            assertNotNull(store().current())
            now++
            assertNull(grant.current())
            assertNull(store().current())
        }
    }

    private fun gate() = SafetyGate(
        { PhonePolicies(builtInPackages = listOf("example.app"), denyPackages = listOf("blocked.app")) },
        PhoneTasks(), { null }, standingGrant = { true },
    )

    @Test fun knownVisualTapsAreWaivedButUnverifiedCoordinatesAndSensitiveLabelsStillAsk() {
        val gate = gate()
        val tap = PhoneAction.TapXY("s1", 10, 10, PhoneAction.CoordinateGesture.TAP)
        val target = TargetInfo("s1", 1, "button", "Open", "example.app", "Example", false, false, false)
        val visual = VisualTarget(VisualScope.Main(Any(), Any(), 1, "example.app"), target)
        assertTrue(gate.checkWrite(WriteKind.TAP_XY, target, "example.app", "Example",
            coordinate = tap, visual = visual) is SafetyGate.Verdict.Standing)
        assertTrue(gate.checkWrite(WriteKind.TAP_XY, null, "example.app", "Example",
            coordinate = tap) is SafetyGate.Verdict.Confirm)
        for (label in listOf("Pay", "Transfer", "Place order", "Uninstall")) {
            val sensitive = target.copy(label = label)
            assertTrue(gate.checkWrite(WriteKind.TAP_XY, sensitive, "example.app", "Example",
                coordinate = tap, visual = visual.copy(target = sensitive)) is SafetyGate.Verdict.Confirm)
        }
    }

    @Test fun secretsAndSystemPagesStayBlockedAndSubmitKeepsAnIndependentPrompt() {
        val gate = gate()
        val field = TargetInfo("s1", 1, "field", "Event title", "example.app", "Example", false, false, true)
        val secret = field.copy(isSecretField = true)
        assertTrue(gate.checkWrite(WriteKind.TYPE, secret, "example.app", "Example") is SafetyGate.Verdict.Refuse)
        assertTrue(gate.checkWrite(WriteKind.TAP, null, "com.android.settings", null) is SafetyGate.Verdict.Refuse)
        val submit = gate.checkWrite(WriteKind.TYPE, field, "example.app", "Example", typed = "test", submit = true)
        assertTrue(submit is SafetyGate.Verdict.Confirm && submit.onlyOnce)
    }

    @Test fun movingPermittedAppsMaySkipThePromptAndUnknownIntentsMayNot() {
        val gate = gate()
        assertTrue(gate.confirmation("move", "example.app", "Example", "move-to-background") is SafetyGate.Verdict.Standing)
        assertTrue(gate.confirmation("move", "blocked.app", "Blocked", "move-to-background") is SafetyGate.Verdict.Confirm)
        assertTrue(gate.confirmation("open", null, null, "unknown-handler") is SafetyGate.Verdict.Confirm)
    }

    @Test fun revokedLeasesCannotBeReusedAndAuditRetainsOnlyMaskedLatestRows() {
        val grant = store()
        assertTrue(grant.confirmLocally(0))
        val previous = checkNotNull(grant.current())
        assertTrue(grant.revoke())
        assertTrue(grant.confirmLocally(0))
        assertFalse(grant.record(previous, "type", "example.app", true))
        val current = checkNotNull(grant.current())
        repeat(201) {
            now++
            assertTrue(grant.record(current, "type", "example.app", true))
        }
        val durable = store().recent()
        assertEquals(200, durable.size)
        val newest = Json.parse(durable.first()) as Map<*, *>
        assertEquals(now, (newest["time"] as Number).toLong())
        assertEquals("standing-grant", newest["reason"])
        assertEquals("••••", newest["input"])
        assertEquals("example.app", newest["package"])
    }
}
