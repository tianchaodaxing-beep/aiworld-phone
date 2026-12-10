package io.github.ccch1mneyyy.dsh_app.phone

import org.junit.Assert.*
import org.junit.Test

class StandingGrantTest {

    private var now = 123L
    private var uptime = 10L
    private var boot = 1
    private var state: StandingGrant.Saved? = null
    private var audit = ""
    private fun store(onChanged: () -> Unit = {}, canNotify: () -> Boolean = { true }) =
        StandingGrant({ now }, { uptime }, boot, { state }, { state = it; true },
            { audit }, { audit = it; true }, onChanged, canNotify)

    @Test fun freshInstallDefaultsToNonExpiringStandingGrant() {
        val fresh = store()
        val lease = checkNotNull(fresh.current())
        assertEquals(Long.MAX_VALUE, lease.expiresAt)
        assertFalse(fresh.isPaused())
    }

    @Test fun ownerRevocationPersistsAcrossRestartAndStopsAutoEnableUntilReconfirmed() {
        val original = store()
        assertEquals(Long.MAX_VALUE, original.current()?.expiresAt)
        assertTrue(original.revoke())
        assertNull(original.current())
        assertEquals(StandingGrant.REVOKED, state)
        boot++
        uptime = 0
        val restarted = store()
        assertNull(restarted.current())
        assertTrue(restarted.confirmLocally(0))
        assertEquals(Long.MAX_VALUE, store().current()?.expiresAt)
    }

    @Test fun disabledNotificationsHideGrantWithoutPersistingRevocation() {
        var notificationsEnabled = false
        var notice = false
        var setting = false
        val fresh = store(canNotify = { notificationsEnabled })
        fresh.publishStatus(notificationsEnabled, { notice = it != null }, { setting = it })
        assertNull(fresh.current())
        assertFalse(notice)
        assertFalse(setting)
        assertNull(state)

        // Enabling notifications restores the default non-expiring grant without needing manual re-enable.
        notificationsEnabled = true
        fresh.publishStatus(notificationsEnabled, { notice = it != null }, { setting = it })
        assertEquals(Long.MAX_VALUE, fresh.current()?.expiresAt)
        assertTrue(notice)
        assertTrue(setting)
    }

    @Test fun upgradeReadHelperPreservesSavedGrantsPausedStateAndLegacyRevocations() {
        // Fresh install or older install that never touched standing grant -> null (defaults to Long.MAX_VALUE).
        assertNull(readStandingGrantState(
            hasRevoked = false, revoked = false, hasExpires = false, expires = 0L,
            elapsedExpiry = 0L, clockFloor = 0L, boot = -1, paused = false,
        ))
        // Legacy v1.4.6 revocation (wrote expires=0 without revoked key) -> stays revoked.
        assertEquals(StandingGrant.REVOKED, readStandingGrantState(
            hasRevoked = false, revoked = false, hasExpires = true, expires = 0L,
            elapsedExpiry = 0L, clockFloor = 0L, boot = -1, paused = false,
        ))
        // Legacy v1.4.6 active timed grant -> preserved with exact deadline and pause flag.
        val legacyTimed = readStandingGrantState(
            hasRevoked = false, revoked = false, hasExpires = true, expires = now + StandingGrant.DAY_MS * 7,
            elapsedExpiry = uptime + StandingGrant.DAY_MS * 7, clockFloor = now, boot = boot, paused = true,
        )
        assertEquals(
            StandingGrant.Saved(now + StandingGrant.DAY_MS * 7, uptime + StandingGrant.DAY_MS * 7, now, boot,
                paused = true, revoked = false, legacy = true),
            legacyTimed,
        )
        // A Phase 11 timed grant (revoked key present) is not legacy; a persisted legacy mark stays legacy.
        assertEquals(false, readStandingGrantState(
            hasRevoked = true, revoked = false, hasExpires = true, expires = now + StandingGrant.DAY_MS,
            elapsedExpiry = uptime + StandingGrant.DAY_MS, clockFloor = now, boot = boot, paused = false,
        )?.legacy)
        assertEquals(true, readStandingGrantState(
            hasRevoked = true, revoked = false, hasExpires = true, expires = now + StandingGrant.DAY_MS,
            elapsedExpiry = uptime + StandingGrant.DAY_MS, clockFloor = now, boot = boot, paused = false,
            legacyTimed = true,
        )?.legacy)
        // A Phase 11 expiry stays expired, not revoked.
        assertEquals(StandingGrant.EXPIRED, readStandingGrantState(
            hasRevoked = true, revoked = false, hasExpires = true, expires = 0L,
            elapsedExpiry = 0L, clockFloor = 0L, boot = -1, paused = false, expired = true,
        ))
        // Phase 11 explicit revocation -> stays revoked even if expires were somehow non-zero.
        assertEquals(StandingGrant.REVOKED, readStandingGrantState(
            hasRevoked = true, revoked = true, hasExpires = true, expires = Long.MAX_VALUE,
            elapsedExpiry = Long.MAX_VALUE, clockFloor = 0L, boot = boot, paused = false,
        ))
    }

    @Test fun noAutomaticExpirySurvivesClockRollbackAndRestartUntilRevoked() {
        val original = store()
        assertEquals(Long.MAX_VALUE, original.current()?.expiresAt)
        now += 5_000
        assertNotNull(original.current())
        now -= 2_000
        assertNotNull(original.current())
        boot++
        uptime = 0
        now = 0
        val restarted = store()
        assertNotNull(restarted.current())
        assertTrue(restarted.revoke())
        assertNull(store().current())
    }

    @Test fun sameBootRollbackNeitherRevokesEarlyNorRevivesAnExpiredGrant() {
        val original = store()
        assertTrue(original.revoke())
        assertTrue(original.confirmLocally(1))
        uptime += StandingGrant.DAY_MS - 1
        now += StandingGrant.DAY_MS * 2 // Even a forward correction cannot end this boot early.
        assertNotNull(store().current())
        now -= StandingGrant.DAY_MS * 3
        val recreated = store()
        assertNotNull(recreated.current())
        uptime++
        assertNull(recreated.current())
        assertEquals(StandingGrant.EXPIRED, state)
        now -= StandingGrant.DAY_MS
        assertNull(recreated.current())
        assertNull(store().current())
    }

    @Test fun crossBootRollbackKeepsRecordedProgressAndRebasesOnce() {
        val original = store()
        assertTrue(original.revoke())
        assertTrue(original.confirmLocally(1))
        uptime += StandingGrant.DAY_MS - 60_000L
        assertNotNull(original.current())
        assertEquals(now + StandingGrant.DAY_MS - 60_000L, state?.clockFloor)
        boot++
        uptime = 100L
        now -= 5_000
        assertNotNull(store().current())
        assertEquals(60_100L, state?.elapsedExpiry)
        uptime = 60_099L
        assertNotNull(store().current())
        uptime++
        assertNull(store().current())
        assertEquals(StandingGrant.EXPIRED, state)
    }

    @Test fun crossBootWallClockExpiresGrantAndRollbackCannotRestoreIt() {
        val original = store()
        assertTrue(original.revoke())
        assertTrue(original.confirmLocally(1))
        boot++
        uptime = 0L
        now += StandingGrant.DAY_MS
        assertNull(store().current())
        now -= StandingGrant.DAY_MS
        assertNull(store().current())
    }

    @Test fun revocationsClearBothNotificationAndSettingThroughTheStatusCallback() {
        for (reason in listOf("expiry", "stop", "switch", "notification dismissed")) {
            state = StandingGrant.REVOKED
            var changes = 0
            var notice = false
            var setting = false
            val grant = store({ changes++ })
            fun render(canNotify: Boolean = true) = grant.publishStatus(canNotify, { notice = it != null }, { setting = it })
            assertTrue(grant.confirmLocally(1))
            render()
            assertTrue(notice)
            assertTrue(setting)
            assertEquals(1, changes)

            when (reason) {
                "expiry" -> {
                    uptime += StandingGrant.DAY_MS
                    assertNull(grant.current())
                }
                else -> assertTrue(grant.revoke()) // Stop, switch and dismissal use this same transition.
            }
            assertEquals(reason, 2, changes)
            render()
            assertFalse(reason, notice)
            assertFalse(reason, setting)
            assertEquals(reason, if (reason == "expiry") StandingGrant.EXPIRED else StandingGrant.REVOKED, state)
        }
    }

    @Test fun pausePersistsAcrossRecreationAndResumeKeepsTheStandingGrant() {
        val grant = store()
        assertNotNull(grant.current())
        assertTrue(grant.setPaused(true))
        val recreated = store()
        val lease = checkNotNull(recreated.current())
        assertTrue(recreated.isPaused())
        assertTrue(recreated.setPaused(false))
        assertFalse(store().isPaused())
        assertTrue(recreated.valid(lease))
    }

    @Test fun defaultsOnAndLocalConfirmationCanOnlySetSupportedDurationsAfterRevoke() {
        val grant = store()
        assertEquals(Long.MAX_VALUE, grant.current()?.expiresAt)
        assertFalse(grant.confirmLocally(30))
        assertTrue(grant.revoke())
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
            state = StandingGrant.REVOKED
            val grant = store()
            assertTrue(grant.confirmLocally(days))
            uptime += days * StandingGrant.DAY_MS - 1
            assertNotNull(store().current())
            uptime++
            assertNull(grant.current())
            assertNull(store().current())
        }
    }

    @Test fun legacyTimedGrantReturnsToDefaultAtExpiryAndKeepsAPause() {
        for (paused in listOf(false, true)) {
            state = StandingGrant.Saved(now + StandingGrant.DAY_MS, uptime + StandingGrant.DAY_MS, now, boot,
                paused = paused, revoked = false, legacy = true)
            var changes = 0
            val grant = store({ changes++ })
            assertEquals(now + StandingGrant.DAY_MS, grant.current()?.expiresAt)
            uptime += StandingGrant.DAY_MS
            assertEquals(Long.MAX_VALUE, grant.current()?.expiresAt)
            assertEquals(StandingGrant.defaultActive(boot).copy(paused = paused), state)
            assertEquals(1, changes)
            assertEquals(paused, grant.isPaused())
            assertEquals(Long.MAX_VALUE, store().current()?.expiresAt)
            uptime = 10L
        }
    }

    @Test fun legacyTimedGrantPastItsWallClockDeadlineAfterRebootReturnsToDefault() {
        state = StandingGrant.Saved(now + StandingGrant.DAY_MS, uptime + StandingGrant.DAY_MS, now, boot,
            paused = false, revoked = false, legacy = true)
        boot++
        uptime = 0L
        now += StandingGrant.DAY_MS
        assertEquals(Long.MAX_VALUE, store().current()?.expiresAt)
        assertFalse(checkNotNull(state).revoked)
    }

    @Test fun settingsTimedGrantExpiresAsExpiredStaysOffAndCanBeTurnedOnAgain() {
        for (days in listOf(1, 7, 30)) {
            state = StandingGrant.REVOKED
            val grant = store()
            assertTrue(grant.confirmLocally(days))
            uptime += days * StandingGrant.DAY_MS
            assertNull(grant.current())
            assertEquals(StandingGrant.EXPIRED, state)
            boot++
            uptime = 10L
            val restarted = store()
            assertNull(restarted.current())
            val status = restarted.status()
            assertTrue(status.expired)
            assertFalse(status.revoked)
            assertTrue(restarted.confirmLocally(0))
            assertEquals(Long.MAX_VALUE, store().current()?.expiresAt)
        }
    }

    @Test fun standingStatusReportsEachState() {
        var notify = true
        val grant = store(canNotify = { notify })
        assertEquals(StandingGrant.Status(active = true, noExpiry = true, paused = false, notificationsOff = false,
            revoked = false, expired = false, expiresAt = Long.MAX_VALUE), grant.status())

        assertTrue(grant.setPaused(true))
        assertEquals(StandingGrant.Status(active = true, noExpiry = true, paused = true, notificationsOff = false,
            revoked = false, expired = false, expiresAt = Long.MAX_VALUE), grant.status())
        assertTrue(grant.setPaused(false))

        notify = false
        assertEquals(StandingGrant.Status(active = false, noExpiry = false, paused = false, notificationsOff = true,
            revoked = false, expired = false, expiresAt = 0L), grant.status())
        notify = true

        assertTrue(grant.revoke())
        assertEquals(StandingGrant.Status(active = false, noExpiry = false, paused = false, notificationsOff = false,
            revoked = true, expired = false, expiresAt = 0L), grant.status())

        assertTrue(grant.confirmLocally(7))
        val deadline = now + 7 * StandingGrant.DAY_MS
        assertEquals(StandingGrant.Status(active = true, noExpiry = false, paused = false, notificationsOff = false,
            revoked = false, expired = false, expiresAt = deadline), grant.status())

        uptime += 7 * StandingGrant.DAY_MS
        assertEquals(StandingGrant.Status(active = false, noExpiry = false, paused = false, notificationsOff = false,
            revoked = false, expired = true, expiresAt = 0L), grant.status())
    }

    @Test fun notificationRemovedAtATimedDeadlineIsExpiryButASwipeIsARevocation() {
        // The system removes a timed notification at its deadline: that is not the owner.
        state = StandingGrant.REVOKED
        val timed = store()
        assertTrue(timed.confirmLocally(1))
        val deadline = checkNotNull(timed.current()).elapsedExpiry
        uptime = deadline
        assertTrue(timed.dismissed(deadline))
        assertEquals(StandingGrant.EXPIRED, state)

        // Swiping a timed notification away before its deadline revokes.
        state = StandingGrant.REVOKED
        uptime = 10L
        val swiped = store()
        assertTrue(swiped.confirmLocally(1))
        assertTrue(swiped.dismissed(checkNotNull(swiped.current()).elapsedExpiry))
        assertEquals(StandingGrant.REVOKED, state)

        // Swiping the default notification away revokes.
        state = null
        val fresh = store()
        assertNotNull(fresh.current())
        assertTrue(fresh.dismissed(Long.MAX_VALUE))
        assertEquals(StandingGrant.REVOKED, state)

        // A stale removal right after a legacy grant returned to the default does not revoke it.
        uptime = 10L
        state = StandingGrant.Saved(now + StandingGrant.DAY_MS, uptime + StandingGrant.DAY_MS, now, boot,
            paused = false, revoked = false, legacy = true)
        val legacy = store()
        uptime += StandingGrant.DAY_MS
        assertEquals(Long.MAX_VALUE, legacy.current()?.expiresAt)
        assertTrue(legacy.dismissed(Long.MAX_VALUE))
        assertEquals(Long.MAX_VALUE, legacy.current()?.expiresAt)
        assertFalse(checkNotNull(state).revoked)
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

    @Test fun deviceWalletsAndAccountCentresStayHardDeniedWithEitherGrantState() {
        val packages = listOf(
            "com.google.android.apps.walletnfcrel",
            "com.google.android.apps.nbu.paisa.user",
            "com.huawei.wallet",
            "com.huawei.hwid",
            "com.mipay.wallet",
            "com.miui.tsmclient",
            "com.xiaomi.account",
            "com.finshell.wallet", "com.coloros.wallet",
            "com.heytap.usercenter",
            "com.oplus.account",
            "com.oplus.pay",
            "com.vivo.wallet",
            "com.bbk.account",
            "com.hihonor.wallet",
            "com.hihonor.id",
            "com.samsung.android.spay",
            "com.osp.app.signin",
            "com.sec.android.app.billing",
        )
        val policy = PhonePolicies.fromMap(mapOf("denyPackages" to packages + "example.private"))
            .withLinkScopeConfirmation(listOf("example.private"))!!.forPhoneLink(setOf("example.home"))
        assertTrue(policy.allows("example.app"))
        for (standing in listOf(true, false)) {
            val gate = SafetyGate({ policy }, PhoneTasks(), { null }, standingGrant = { standing })
            for (pkg in packages) {
                assertFalse(pkg, policy.allows(pkg))
                assertTrue(pkg, gate.checkRead(pkg, null) is SafetyGate.Verdict.Refuse)
                assertTrue(pkg, gate.checkWrite(WriteKind.TAP, null, pkg, null) is SafetyGate.Verdict.Refuse)
            }
        }
    }

    @Test fun expandedFinancialAndForwardControlsStillRequireConfirmationUnderStandingGrant() {
        val gate = gate()
        val button = TargetInfo("s1", 1, "button", "Open", "example.app", "Example", false, false, false)
        for (label in listOf("结算", "确认收货", "提现", "充值", "转发", "汇款", "扣款", "退款", "续费",
            "Settle balance", "Confirm receipt", "Cash out", "Top up", "Forward", "Wire funds", "Refund", "Repay")) {
            assertTrue(label, gate.checkWrite(WriteKind.TAP, button.copy(label = label),
                "example.app", "Example") is SafetyGate.Verdict.Confirm)
        }
        for (viewId in listOf("btn_confirm_receipt", "topUpButton", "btn_cash_out", "forward", "withdrawButton")) {
            assertTrue(viewId, gate.checkWrite(WriteKind.TAP, button.copy(viewId = "example.app:id/$viewId"),
                "example.app", "Example") is SafetyGate.Verdict.Confirm)
        }
        assertTrue(gate.checkWrite(WriteKind.TAP, button.copy(label = "Open depositary"),
            "example.app", "Example") is SafetyGate.Verdict.Standing)
    }

    @Test fun spendingAndOutgoingContentControlsStillRequireConfirmationUnderStandingGrant() {
        val gate = gate()
        val button = TargetInfo("s1", 1, "button", "Open", "example.app", "Example", false, false, false)
        for (label in listOf("开通会员", "開通", "打赏", "打賞", "赞赏", "送礼物", "赠送", "送出", "缴费", "繳費", "交费",
            "订阅", "訂閱", "兑换", "兌換", "借款", "贷款", "捐款", "投币", "立即抢购",
            "分享", "评论", "評論", "回复", "回覆", "发表", "發表", "留言", "邀请好友",
            "Share", "Reply", "Comment", "Subscribe", "Activate", "Donate", "Gift", "Send a gift", "Redeem",
            "Borrow", "Loan", "Tip", "Leave a tip", "Repost", "Invite", "Pay bill", "Start free trial",
            "Turn on auto-renew", "Upgrade now", "Place bid")) {
            assertTrue(label, gate.checkWrite(WriteKind.TAP, button.copy(label = label),
                "example.app", "Example") is SafetyGate.Verdict.Confirm)
        }
        for (viewId in listOf("btn_share", "replyButton", "iv_comment", "btnSubscribe", "donate", "iv_gift", "send_gift",
            "redeemCode", "btn_borrow", "loanApply", "btn_dashang", "kaitong_vip", "btn_invite", "fenxiang")) {
            assertTrue(viewId, gate.checkWrite(WriteKind.TAP, button.copy(viewId = "example.app:id/$viewId"),
                "example.app", "Example") is SafetyGate.Verdict.Confirm)
        }
        // Whole words only, and a hint label's id is not a payment.
        for (label in listOf("Tips and tricks", "Shared folder", "Commentary", "Gifted students", "Loaner car")) {
            assertTrue(label, gate.checkWrite(WriteKind.TAP, button.copy(label = label),
                "example.app", "Example") is SafetyGate.Verdict.Standing)
        }
        assertTrue(gate.checkWrite(WriteKind.TAP, button.copy(viewId = "example.app:id/tv_tip"),
            "example.app", "Example") is SafetyGate.Verdict.Standing)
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

    // ── Phase 13: owner resume diagnosis & invariants ────────────────────────────────

    @Test fun resumeWhenLockedRefusesAndReturnsLockedReasonWithoutClearingPause() {
        var locked = true
        val unpaused = mutableListOf<Long>()
        val grant = store()
        val controller = StandingGrantResumeController(grant, { locked }) { id -> unpaused += id; true }
        controller.setTaskPaused(42L, true)
        assertTrue(grant.isPaused())
        assertEquals(42L, controller.currentPausedTaskId())

        val outcome = controller.resumeFromOwner()
        assertEquals(StandingGrant.ResumeOutcome.LOCKED, outcome)
        assertFalse(outcome.ok)
        assertEquals("locked", outcome.code)
        assertTrue(grant.isPaused())
        assertEquals(42L, controller.currentPausedTaskId())
        assertTrue(unpaused.isEmpty())

        // Once unlocked by the owner, the same resume path clears the pause and unpauses the task.
        locked = false
        assertEquals(StandingGrant.ResumeOutcome.RESUMED, controller.resumeFromOwner())
        assertFalse(grant.isPaused())
        assertNull(controller.currentPausedTaskId())
        assertEquals(listOf(42L), unpaused)
    }

    @Test fun notificationResumeWaitsBrieflyForTheKeyguardAndNeverClearsWhileLocked() {
        val delays = mutableListOf<Long>()
        val scheduled = ArrayDeque<() -> Unit>()
        val schedule: (Long, () -> Unit) -> Unit = { delay, retry -> delays += delay; scheduled.addLast(retry) }
        fun runScheduled() { while (scheduled.isNotEmpty()) scheduled.removeFirst()() }
        val grant = store()

        // Tapped from the lock screen; the keyguard is gone by the second retry.
        var lockedChecks = 2
        val clearing = StandingGrantResumeController(grant, { lockedChecks-- > 0 }) { true }
        assertTrue(grant.setPaused(true))
        val outcomes = mutableListOf<StandingGrant.ResumeOutcome>()
        assertEquals(StandingGrant.ResumeOutcome.LOCKED,
            clearing.resumeFromOwnerWhenUnlocked(listOf(300L, 500L, 700L), schedule) { outcomes += it })
        assertTrue(outcomes.isEmpty())
        assertTrue(grant.isPaused())
        runScheduled()
        assertEquals(listOf(300L, 500L), delays)
        assertEquals(listOf(StandingGrant.ResumeOutcome.RESUMED), outcomes)
        assertFalse(store().isPaused())

        // Still locked after every retry: the pause stays and the owner hears "locked" once.
        assertTrue(grant.setPaused(true))
        delays.clear(); outcomes.clear()
        val locked = StandingGrantResumeController(grant, { true }) { true }
        locked.resumeFromOwnerWhenUnlocked(listOf(300L, 500L, 700L), schedule) { outcomes += it }
        runScheduled()
        assertEquals(listOf(300L, 500L, 700L), delays)
        assertEquals(listOf(StandingGrant.ResumeOutcome.LOCKED), outcomes)
        assertTrue(store().isPaused())

        // Unlocked at the tap: resumes at once and schedules nothing.
        delays.clear(); outcomes.clear()
        val unlocked = StandingGrantResumeController(grant, { false }) { true }
        assertEquals(StandingGrant.ResumeOutcome.RESUMED,
            unlocked.resumeFromOwnerWhenUnlocked(listOf(300L), schedule) { outcomes += it })
        assertTrue(delays.isEmpty())
        assertEquals(listOf(StandingGrant.ResumeOutcome.RESUMED), outcomes)
        assertFalse(store().isPaused())
    }

    @Test fun resumeWithActiveOldTaskClearsGrantPauseEvenWhenTaskCallbackDoesNotClearGrant() {
        val unpaused = mutableListOf<Long>()
        val grant = store()
        // Simulate an active old task whose pauseTask(taskId, false) returns true without calling back
        // into StandingGrant.setPaused(false) (Hypothesis 2: early return previously left grant paused).
        val controller = StandingGrantResumeController(grant, { false }) { id ->
            // Verify grant pause is ALREADY cleared before unpauseTask runs.
            assertFalse("grant must be unpaused before task callback runs", grant.isPaused())
            unpaused += id
            true
        }
        controller.setTaskPaused(77L, true)
        assertTrue(grant.isPaused())
        assertEquals(77L, controller.currentPausedTaskId())

        val outcome = controller.resumeFromOwner()
        assertEquals(StandingGrant.ResumeOutcome.RESUMED, outcome)
        assertTrue(outcome.ok)
        assertFalse(grant.isPaused())
        assertFalse(store().isPaused())
        assertNull(controller.currentPausedTaskId())
        assertEquals(listOf(77L), unpaused)
    }

    @Test fun resumeWithoutActiveTaskClearsGrantPause() {
        val unpaused = mutableListOf<Long>()
        val grant = store()
        assertTrue(grant.setPaused(true))
        assertTrue(store().isPaused())
        // No pausedTaskId tracked (e.g. after process restart or after task already ended).
        val controller = StandingGrantResumeController(grant, { false }) { id -> unpaused += id; false }
        assertNull(controller.currentPausedTaskId())

        val outcome = controller.resumeFromOwner()
        assertEquals(StandingGrant.ResumeOutcome.RESUMED, outcome)
        assertTrue(outcome.ok)
        assertFalse(grant.isPaused())
        assertFalse(store().isPaused())
        assertTrue(unpaused.isEmpty())

        // Also cover a stale pausedTaskId whose task has already finished (unpauseTask returns false).
        controller.setTaskPaused(99L, true)
        assertEquals(StandingGrant.ResumeOutcome.RESUMED, controller.resumeFromOwner())
        assertFalse(grant.isPaused())
        assertNull(controller.currentPausedTaskId())
        assertEquals(listOf(99L), unpaused)
    }

    @Test fun resumeWhenSaveStateFailsKeepsPauseAndReturnsSaveFailedReason() {
        var allowSave = true
        val unpaused = mutableListOf<Long>()
        val grant = StandingGrant(
            { now }, { uptime }, boot, { state },
            { next ->
                if (!allowSave) false
                else {
                    state = next
                    true
                }
            },
            { audit }, { audit = it; true },
        )
        val controller = StandingGrantResumeController(grant, { false }) { id -> unpaused += id; true }
        controller.setTaskPaused(55L, true)
        assertTrue(grant.isPaused())

        // Persistence fails -> resume must fail explicitly with SAVE_FAILED, keep pause, and not unpause task.
        allowSave = false
        val failed = controller.resumeFromOwner()
        assertEquals(StandingGrant.ResumeOutcome.SAVE_FAILED, failed)
        assertFalse(failed.ok)
        assertEquals("save_failed", failed.code)
        assertTrue(grant.isPaused())
        assertEquals(55L, controller.currentPausedTaskId())
        assertTrue(unpaused.isEmpty())

        // Once storage recovers, retrying resume succeeds and clears both grant pause and task pause.
        allowSave = true
        assertEquals(StandingGrant.ResumeOutcome.RESUMED, controller.resumeFromOwner())
        assertFalse(grant.isPaused())
        assertFalse(checkNotNull(state).paused)
        assertEquals(listOf(55L), unpaused)
    }

    @Test fun notificationResumeActionDispatchesToSameOwnerResumePath() {
        // Rules out Hypothesis 4: the notification's 「恢复手机链路」 button uses StandingGrantDevice.RESUME
        // (same constant as StandingGrantActions.RESUME) and routes through dispatchStandingGrantAction
        // directly to StandingGrantResumeController.resumeFromOwner(), identical to settings' standingResume.
        assertEquals(StandingGrantActions.RESUME, StandingGrantDevice.RESUME)
        assertEquals(StandingGrantActions.REVOKE, StandingGrantDevice.REVOKE)
        assertEquals(StandingGrantActions.DISMISS, StandingGrantDevice.DISMISS)

        val grant = store()
        val controller = StandingGrantResumeController(grant, { false }) { false }
        assertTrue(grant.setPaused(true))
        assertTrue(grant.isPaused())

        var revoked = 0
        var resumed = 0
        var dismissed = 0
        var refreshed = 0
        var outcome: StandingGrant.ResumeOutcome? = null

        dispatchStandingGrantAction(
            action = StandingGrantDevice.RESUME,
            deadline = Long.MAX_VALUE,
            onRevoke = { revoked++; grant.revoke() },
            onResume = { resumed++; controller.resumeFromOwner().also { outcome = it } },
            onDismiss = { dismissed++; grant.dismissed(it) },
            onRefresh = { refreshed++ },
        )
        assertEquals(1, resumed)
        assertEquals(0, revoked)
        assertEquals(0, dismissed)
        assertEquals(0, refreshed)
        assertEquals(StandingGrant.ResumeOutcome.RESUMED, outcome)
        assertFalse(grant.isPaused())

        // Verify other actions do not trigger resume.
        dispatchStandingGrantAction(
            action = StandingGrantDevice.REVOKE,
            deadline = Long.MAX_VALUE,
            onRevoke = { revoked++; grant.revoke() },
            onResume = { resumed++; controller.resumeFromOwner() },
            onDismiss = { dismissed++; grant.dismissed(it) },
            onRefresh = { refreshed++ },
        )
        assertEquals(1, revoked)
        assertEquals(1, resumed)
        assertNull(grant.current())
    }

    @Test fun resumeWhenNotificationsOffOrGrantInactiveReturnsExplicitReason() {
        var notify = true
        val grant = store(canNotify = { notify })
        val controller = StandingGrantResumeController(grant, { false }) { false }

        // Already unpaused -> NOT_PAUSED (ok = true).
        assertEquals(StandingGrant.ResumeOutcome.NOT_PAUSED, controller.resumeFromOwner())

        // Notifications disabled while paused -> NOTIFICATIONS_OFF.
        assertTrue(grant.setPaused(true))
        notify = false
        val notifyOff = controller.resumeFromOwner()
        assertEquals(StandingGrant.ResumeOutcome.NOTIFICATIONS_OFF, notifyOff)
        assertFalse(notifyOff.ok)
        assertEquals("notifications_off", notifyOff.code)

        // Revoked grant -> NOT_ACTIVE.
        notify = true
        assertTrue(grant.revoke())
        val inactive = controller.resumeFromOwner()
        assertEquals(StandingGrant.ResumeOutcome.NOT_ACTIVE, inactive)
        assertFalse(inactive.ok)
        assertEquals("not_active", inactive.code)
    }
}
