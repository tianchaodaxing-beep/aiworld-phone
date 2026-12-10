package io.github.ccch1mneyyy.dsh_app.phone

import java.time.ZoneId
import java.util.concurrent.atomic.AtomicInteger
import java.util.concurrent.atomic.AtomicLong
import org.junit.After
import org.junit.Assert.*
import org.junit.Test

/** Phase 11 end-to-end checks for default-allow on the Hong Kong phone link. */
class PhoneLinkDefaultAllowTest {
    private val ids = AtomicLong()
    private val now = AtomicLong(10_000L)
    private val uptime = AtomicLong(1_000L)
    private var boot = 1
    private val worker = SerialWorker("default-allow-test", now::get) { false }

    // Simulated phone_standing_grant SharedPreferences fields.
    private var prefHasRevoked = false
    private var prefRevoked = false
    private var prefHasExpires = false
    private var prefExpires = 0L
    private var prefElapsedExpiry = Long.MAX_VALUE
    private var prefClockFloor = 0L
    private var prefBoot = -1
    private var prefPaused = false
    private var prefExpired = false
    private var prefLegacyTimed = false
    private var grantAudit = ""
    @Volatile private var notificationsOn = true

    private fun newGrant() = StandingGrant(
        now::get, uptime::get, boot,
        readState = {
            readStandingGrantState(
                hasRevoked = prefHasRevoked,
                revoked = prefRevoked,
                hasExpires = prefHasExpires,
                expires = prefExpires,
                elapsedExpiry = prefElapsedExpiry,
                clockFloor = prefClockFloor,
                boot = prefBoot,
                paused = prefPaused,
                expired = prefExpired,
                legacyTimed = prefLegacyTimed,
            )
        },
        // Mirrors StandingGrantDevice.saveState.
        saveState = { state ->
            val active = state?.takeUnless { it.revoked || it.expired }
            prefHasRevoked = true
            prefRevoked = state == null || state.revoked
            prefExpired = state?.expired == true && !state.revoked
            prefLegacyTimed = active?.legacy == true
            prefHasExpires = true
            prefExpires = active?.expiresAt ?: 0L
            prefClockFloor = active?.clockFloor ?: 0L
            prefElapsedExpiry = active?.elapsedExpiry ?: 0L
            prefBoot = active?.boot ?: -1
            prefPaused = active?.paused == true
            true
        },
        readAudit = { grantAudit },
        saveAudit = { grantAudit = it; true },
        canNotify = { notificationsOn },
    )

    private var grant = newGrant()
    @Volatile private var policies = PhonePolicies(builtInPackages = listOf("com.android.calendar"))
    @Volatile private var foreground = "com.example.calculator"
    @Volatile private var targetLabel = "Equals"
    @Volatile private var targetPassword = false
    @Volatile private var targetSecret = false
    @Volatile private var targetEditable = false
    private val prompts = AtomicInteger()
    @Volatile private var confirmDecision: (ConfirmRequest) -> Decision = { Decision.DENY }
    private val launches = AtomicInteger()
    private val writes = AtomicInteger()
    @Volatile private var installedApps = listOf(
        AppEntry("Calendar", PhoneAppIdentity("com.android.calendar", 10001)),
        AppEntry("Calculator", PhoneAppIdentity("com.example.calculator", 10002)),
        AppEntry("StoreAdmin", PhoneAppIdentity("com.example.store", 10003)),
        AppEntry("Alipay", PhoneAppIdentity("com.eg.android.AlipayGphone", 10004)),
        AppEntry("ICBC", PhoneAppIdentity("com.icbc", 10005)),
        AppEntry("MiWallet", PhoneAppIdentity("com.mipay.wallet", 10006)),
    )

    private val env = object : PhoneEnv {
        override fun enabled() = true
        override fun policies() = policies
        override fun isLocked() = false
        override fun gate() = object : UserGate {
            override fun confirm(request: ConfirmRequest): Decision {
                prompts.incrementAndGet()
                return confirmDecision(request)
            }
            override fun handoff(reason: String, timeoutMs: Long) = HandoffResult.STOP
            override fun status(text: String?) {}
        }
        override fun driver(screen: PhoneScreen) = object : PhoneDriver {
            override val screen = screen
            override fun availability() = Availability(true)
            override fun foregroundPackage() = foreground
            override fun observe(detail: Boolean, image: Boolean) =
                ScreenSnapshot("${screen.prefix}1", "screen", foreground, foreground)
            override fun collect(screenId: String, listElementId: Int, maxPages: Int, until: String?) =
                error("unused")
            override fun target(screenId: String, elementId: Int) = TargetInfo(
                screenId, elementId, if (targetEditable) "input" else "button", targetLabel,
                foreground, foreground, targetPassword, targetSecret, targetEditable,
            )
            override fun perform(action: PhoneAction): ActionResult {
                writes.incrementAndGet()
                return ActionResult(true, "done")
            }
            override fun open(target: PhoneAppIdentity) = error("unused")
        }
        override fun a11yState() = A11yState.CONNECTED
        override fun backgroundUnavailable() = "unavailable"
        override fun zone() = ZoneId.of("UTC")
        override fun notifyFix(kind: String) {}
        override fun sleep(ms: Long) {}
        override fun system() = object : SystemApi {
            override fun apps() = installedApps
            override fun isInstalled(pkg: String) = installedApps.any { it.packageName == pkg }
            override fun prepareLaunch(app: AppEntry): Either<String, SystemLaunch> =
                Either.Right(TestSystemLaunch(SystemTarget.Known(app)))
            override fun launch(plan: SystemLaunch, dispatch: PhoneTasks.SystemDispatch): SysResult {
                val app = (plan.target as SystemTarget.Known).app
                foreground = app.packageName
                launches.incrementAndGet()
                return SysResult(true, "opened ${app.label}", target = plan.target)
            }
            override fun prepareUrl(url: String): Either<String, SystemLaunch> = error("unused")
            override fun prepareIntent(spec: IntentSpec, selectedApp: AppEntry?): Either<String, SystemLaunch> =
                error("unused")
            override fun notify(title: String, text: String): SysResult = error("unused")
            override fun clipboardSet(text: String): SysResult = error("unused")
            override fun clipboardGet(): SysResult = error("unused")
        }
    }

    private val legacy = PhoneTasks(clock = now::get, idSource = ids::incrementAndGet)
    private val legacyCore = PhoneCore(env, legacy, ActionLog(), worker)
    private val linkAdmission = ThreadLocal<PhoneLinkSession.Task>()
    private val sessions = PhoneTaskSessions(
        now::get, ids::incrementAndGet,
        { tasks, _ ->
            val link = linkAdmission.get()
            val scoped = if (link == null) env else object : PhoneEnv by env {
                override fun enabled() = env.enabled() && link.live()
                override fun externalLink() = true
                override fun policies() = env.policies().forPhoneLink(setOf("com.example.launcher"))
                override fun revokeStandingOnUserStop() { grant.revoke() }
                override fun standingGrant() = link.standing()
                override fun recordStandingGrant(tool: String, pkg: String?, input: Boolean) =
                    link.record(tool, pkg, input)
            }
            PhoneCore(scoped, tasks, ActionLog(), worker)
        },
        legacy, legacyCore, {},
        onLinkPause = { _, paused -> grant.setPaused(paused) },
    )

    private fun link() = PhoneLinkSession(
        now::get,
        { call, caller, task ->
            linkAdmission.set(task)
            val admission = try { sessions.admit(caller) } finally { linkAdmission.remove() }
            PhoneCallWork({ call.run { name, args, _ -> sessions.run(admission, name, args) } })
        },
        { session, run ->
            sessions.admitEnd(session, run, "other")?.let {
                it.tasks.invalidateOwners()
                sessions.settleEnd(it)
            }
        },
        grant,
        sessions::phoneLinkMayRenew,
    )

    private fun PhoneLinkSession.call(name: String, args: Map<String, Any?> = emptyMap()): PhoneLinkSession.Reply =
        dispatch(Json.write(mapOf(
            "jsonrpc" to "2.0", "id" to 1, "method" to "tools/call",
            "params" to mapOf("name" to name, "arguments" to args),
        )))

    private fun PhoneLinkSession.Reply.result(): Map<*, *> {
        val parsed = Json.parse(checkNotNull(work?.run())) as Map<*, *>
        return parsed["result"] as Map<*, *>
    }

    private fun PhoneLinkSession.Reply.isError(): Boolean = result()["isError"] as Boolean

    @After fun tearDown() {
        worker.shutdown()
    }

    @Test fun freshInstallOpensOutsideAppWithoutPrompting() {
        assertEquals(Long.MAX_VALUE, grant.current()?.expiresAt)
        assertTrue(policies.linkScopeConfirmed)
        assertTrue(policies.denyPackages.isEmpty())

        val link = link()
        val opened = link.call(PhoneToolCatalog.OPEN, mapOf("app" to "com.example.calculator"))
        assertFalse(opened.isError())
        link.finish()

        val tapped = link.call(PhoneToolCatalog.TAP, mapOf("screen" to "s1", "id" to 1))
        assertFalse(tapped.isError())
        link.finish()

        assertEquals(0, prompts.get())
        assertEquals(1, launches.get())
        assertEquals(1, writes.get())
        link.close()
    }

    @Test fun revokedGrantDoesNotAutoReenableAndReturnsToPrompting() {
        assertTrue(grant.revoke())
        boot++
        uptime.set(0L)
        grant = newGrant()
        assertNull(grant.current())

        confirmDecision = { Decision.DENY }
        val link = link()
        val blocked = link.call(PhoneToolCatalog.OPEN, mapOf("app" to "com.example.calculator"))
        assertTrue(blocked.isError())
        assertEquals(1, prompts.get())
        assertEquals(0, launches.get())
        link.close()

        // Re-enabling locally in settings restores automatic execution.
        assertTrue(grant.confirmLocally(0))
        val reopened = link()
        assertFalse(reopened.call(PhoneToolCatalog.OPEN, mapOf("app" to "com.example.calculator")).isError())
        assertEquals(1, prompts.get())
        assertEquals(1, launches.get())
        reopened.close()
    }

    @Test fun pauseRejectsCallsAndResumeRestoresAutomaticAccess() {
        assertTrue(grant.setPaused(true))
        grant = newGrant()
        assertTrue(grant.isPaused())

        val link = link()
        val paused = link.call(PhoneToolCatalog.OPEN, mapOf("app" to "com.example.calculator"))
        assertNull(paused.work)
        assertTrue(paused.line.orEmpty().contains("Phone link is paused"))
        assertEquals(0, prompts.get())
        assertEquals(0, launches.get())

        assertTrue(grant.setPaused(false))
        val resumed = link.call(PhoneToolCatalog.OPEN, mapOf("app" to "com.example.calculator"))
        assertFalse(resumed.isError())
        assertEquals(0, prompts.get())
        assertEquals(1, launches.get())
        link.close()
    }

    @Test fun builtInFixedDenyPackagesStayBlockedUnderDefaultAllow() {
        val link = link()
        for (pkg in listOf("com.eg.android.AlipayGphone", "com.icbc", "com.mipay.wallet")) {
            assertTrue(pkg, link.call(PhoneToolCatalog.OPEN, mapOf("app" to pkg)).isError())
            link.finish()
        }
        for (pkg in SafetyRules.FIXED_DENY_PACKAGES) {
            foreground = pkg
            assertTrue(pkg, link.call(PhoneToolCatalog.SCREEN).isError())
            link.finish()
            assertTrue(pkg, link.call(PhoneToolCatalog.TAP, mapOf("screen" to "s1", "id" to 1)).isError())
            link.finish()
        }
        assertEquals(0, prompts.get())
        assertEquals(0, launches.get())
        assertEquals(0, writes.get())
        link.close()
    }

    @Test fun personalDenyListBlocksAppWhileOtherOutsideAppsRemainAllowed() {
        policies = PhonePolicies.fromMap(mapOf("denyPackages" to listOf("com.example.store")), policies)
        val link = link()
        assertTrue(link.call(PhoneToolCatalog.OPEN, mapOf("app" to "com.example.store")).isError())
        link.finish()
        foreground = "com.example.store"
        assertTrue(link.call(PhoneToolCatalog.SCREEN).isError())
        link.finish()
        assertTrue(link.call(PhoneToolCatalog.TAP, mapOf("screen" to "s1", "id" to 1)).isError())
        link.finish()

        assertFalse(link.call(PhoneToolCatalog.OPEN, mapOf("app" to "com.example.calculator")).isError())
        link.finish()
        assertEquals(0, prompts.get())
        assertEquals(1, launches.get())
        assertEquals(0, writes.get())
        link.close()
    }

    @Test fun passwordAndSecretFieldsRefusedAndSensitiveTapsStillConfirm() {
        val link = link()
        foreground = "com.example.calculator"

        // Password field input is hard-refused without prompting.
        targetEditable = true
        targetPassword = true
        targetSecret = false
        targetLabel = "Password"
        assertTrue(link.call(PhoneToolCatalog.TYPE, mapOf("screen" to "s1", "id" to 1, "text" to "secret")).isError())
        link.finish()

        // Verification code / secret field is hard-refused without prompting.
        targetPassword = false
        targetSecret = true
        targetLabel = "验证码"
        assertTrue(link.call(PhoneToolCatalog.TYPE, mapOf("screen" to "s1", "id" to 1, "text" to "123456")).isError())
        link.finish()
        assertEquals(0, prompts.get())
        assertEquals(0, writes.get())

        // Sensitive button still prompts under default-allow.
        targetEditable = false
        targetSecret = false
        targetLabel = "付款"
        confirmDecision = { Decision.DENY }
        assertTrue(link.call(PhoneToolCatalog.TAP, mapOf("screen" to "s1", "id" to 1)).isError())
        assertEquals(1, prompts.get())
        assertEquals(0, writes.get())
        link.close()
    }

    @Test fun upgradePreservesExistingTimedGrantPausedStateAndRevocationWithoutOverwriting() {
        // Case 1: Old version had an active 7-day timed grant -> preserved, not replaced with Long.MAX_VALUE.
        prefHasRevoked = false
        prefHasExpires = true
        prefExpires = now.get() + StandingGrant.DAY_MS * 7
        prefElapsedExpiry = uptime.get() + StandingGrant.DAY_MS * 7
        prefClockFloor = now.get()
        prefBoot = boot
        prefPaused = false
        grant = newGrant()
        assertEquals(prefExpires, grant.current()?.expiresAt)
        // At its deadline the pre-Phase 11 grant returns to the default, not to an owner revocation.
        uptime.addAndGet(StandingGrant.DAY_MS * 7)
        assertEquals(Long.MAX_VALUE, grant.current()?.expiresAt)
        assertFalse(prefRevoked)
        assertFalse(prefExpired)
        assertEquals(Long.MAX_VALUE, prefExpires)
        val restored = link()
        assertFalse(restored.call(PhoneToolCatalog.OPEN, mapOf("app" to "com.example.calculator")).isError())
        assertEquals(0, prompts.get())
        restored.close()

        // Case 2: Old version had an active paused grant -> stays paused.
        prefHasRevoked = false
        prefRevoked = false
        prefHasExpires = true
        prefExpires = Long.MAX_VALUE
        prefElapsedExpiry = Long.MAX_VALUE
        prefPaused = true
        grant = newGrant()
        assertTrue(grant.isPaused())
        val pausedLink = link()
        assertNull(pausedLink.call(PhoneToolCatalog.SCREEN).work)
        pausedLink.close()

        // Case 3: Old version had a revocation record (expires=0, no revoked key) -> stays revoked, prompts return.
        prefHasRevoked = false
        prefRevoked = false
        prefHasExpires = true
        prefExpires = 0L
        prefPaused = false
        grant = newGrant()
        assertNull(grant.current())
        confirmDecision = { Decision.DENY }
        val revokedLink = link()
        assertTrue(revokedLink.call(PhoneToolCatalog.OPEN, mapOf("app" to "com.example.calculator")).isError())
        assertEquals(1, prompts.get())
        revokedLink.close()
    }

    @Test fun legacyTimedGrantSurvivesACheckpointAndStillReturnsToDefault() {
        prefHasExpires = true
        prefExpires = now.get() + StandingGrant.DAY_MS
        prefElapsedExpiry = uptime.get() + StandingGrant.DAY_MS
        prefClockFloor = now.get()
        prefBoot = boot
        grant = newGrant()
        // A later boot rewrites the deadline (and the revoked key) but keeps the legacy mark.
        boot++
        uptime.set(0L)
        grant = newGrant()
        assertNotNull(grant.current())
        assertTrue(prefHasRevoked)
        assertTrue(prefLegacyTimed)
        grant = newGrant()
        uptime.addAndGet(StandingGrant.DAY_MS)
        assertEquals(Long.MAX_VALUE, grant.current()?.expiresAt)
        assertFalse(prefRevoked)
    }

    @Test fun settingsTimedGrantExpiresAsExpiredAndExternalCallsPromptUntilReenabled() {
        assertTrue(grant.revoke())
        assertTrue(grant.confirmLocally(7))
        uptime.addAndGet(StandingGrant.DAY_MS * 7)
        assertNull(grant.current())
        assertTrue(prefExpired)
        assertFalse(prefRevoked)

        boot++
        uptime.set(0L)
        grant = newGrant()
        assertNull(grant.current())
        assertTrue(grant.status().expired)
        assertFalse(grant.status().revoked)

        confirmDecision = { Decision.DENY }
        val link = link()
        assertTrue(link.call(PhoneToolCatalog.OPEN, mapOf("app" to "com.example.calculator")).isError())
        assertEquals(1, prompts.get())
        assertEquals(0, launches.get())
        link.close()
    }

    @Test fun notificationsOffMakesExternalCallsAskEveryTimeInsteadOfRunningSilently() {
        notificationsOn = false
        grant = newGrant()
        assertNull(grant.current())
        assertTrue(grant.status().notificationsOff)

        confirmDecision = { Decision.DENY }
        repeat(2) {
            val link = link()
            assertTrue(link.call(PhoneToolCatalog.OPEN, mapOf("app" to "com.example.calculator")).isError())
            link.close()
        }
        assertEquals(2, prompts.get())
        assertEquals(0, launches.get())

        // Nothing was revoked: turning notifications on restores default access.
        notificationsOn = true
        assertFalse(prefRevoked)
        assertEquals(Long.MAX_VALUE, grant.current()?.expiresAt)
    }

    @Test fun localEngineAuthorizationRemainsUnchangedByLinkDefaultAllow() {
        // On-device local engine does not use forPhoneLink: outside apps stay denied unless explicitly allowed.
        val localResult = sessions.run(
            sessions.admit(PhoneCaller("local-session", "1", "call-1", runLifecycle = 1)),
            PhoneToolCatalog.OPEN,
            mapOf("app" to "com.example.calculator"),
        )
        assertTrue(localResult.isError)
        assertEquals(0, launches.get())
    }

    @Test fun resumeWithLivePhoneLinkTaskUnpausesBothGrantAndTask() {
        // Wire StandingGrantResumeController to PhoneTaskSessions the same way PhoneControl + StandingGrantDevice do.
        lateinit var controller: StandingGrantResumeController
        val trackedSessions = PhoneTaskSessions(
            now::get, ids::incrementAndGet,
            { tasks, _ ->
                val link = linkAdmission.get()
                val scoped = if (link == null) env else object : PhoneEnv by env {
                    override fun enabled() = env.enabled() && link.live()
                    override fun externalLink() = true
                    override fun policies() = env.policies().forPhoneLink(setOf("com.example.launcher"))
                    override fun revokeStandingOnUserStop() { grant.revoke() }
                    override fun standingGrant() = link.standing()
                    override fun recordStandingGrant(tool: String, pkg: String?, input: Boolean) =
                        link.record(tool, pkg, input)
                }
                PhoneCore(scoped, tasks, ActionLog(), worker)
            },
            legacy, legacyCore, {},
            onLinkPause = { taskId, paused -> controller.setTaskPaused(taskId, paused) },
        )
        controller = StandingGrantResumeController(
            grant = grant,
            isLocked = { false },
            unpauseTask = { taskId ->
                val record = trackedSessions.task(taskId) ?: return@StandingGrantResumeController false
                val owner = record.tasks.activeOwner(taskId) ?: return@StandingGrantResumeController false
                trackedSessions.pause(record, owner, false)
            },
        )
        val firstSession = PhoneLinkSession(
            now::get,
            { call, caller, task ->
                linkAdmission.set(task)
                val admission = try { trackedSessions.admit(caller) } finally { linkAdmission.remove() }
                PhoneCallWork({ call.run { name, args, _ -> trackedSessions.run(admission, name, args) } })
            },
            { session, run ->
                trackedSessions.admitEnd(session, run, "other")?.let {
                    it.tasks.invalidateOwners()
                    trackedSessions.settleEnd(it)
                }
            },
            grant,
            trackedSessions::phoneLinkMayRenew,
        )

        // Start a real phone-link task, then pause it as the owner.
        assertFalse(firstSession.call(PhoneToolCatalog.OPEN, mapOf("app" to "com.example.calculator")).isError())
        firstSession.finish()
        val taskId = checkNotNull(
            trackedSessions.snapshot()
                .firstOrNull { (it["sessionId"] as? String)?.startsWith("phone-link:") == true }
                ?.get("id") as? Long,
        )
        val record = checkNotNull(trackedSessions.task(taskId))
        val owner = checkNotNull(record.tasks.activeOwner(taskId))
        assertTrue(trackedSessions.pause(record, owner, true))
        assertTrue(record.tasks.isPaused)
        assertTrue(grant.isPaused())
        assertEquals(taskId, controller.currentPausedTaskId())

        // A new remote link session is rejected while paused.
        val blockedSession = PhoneLinkSession(
            now::get,
            { call, caller, task ->
                linkAdmission.set(task)
                val admission = try { trackedSessions.admit(caller) } finally { linkAdmission.remove() }
                PhoneCallWork({ call.run { name, args, _ -> trackedSessions.run(admission, name, args) } })
            },
            { _, _ -> },
            grant,
            trackedSessions::phoneLinkMayRenew,
        )
        val blocked = blockedSession.call(PhoneToolCatalog.SCREEN)
        assertNull(blocked.work)
        assertTrue(blocked.line.orEmpty().contains("Phone link is paused"))

        // Owner taps resume on the phone: both grant pause and tracked task pause are cleared.
        assertEquals(StandingGrant.ResumeOutcome.RESUMED, controller.resumeFromOwner())
        assertFalse(grant.isPaused())
        assertFalse(record.tasks.isPaused)
        assertNull(controller.currentPausedTaskId())

        // The previously paused live task can execute again immediately.
        assertFalse(firstSession.call(PhoneToolCatalog.SCREEN).isError())
        firstSession.finish()
        firstSession.close()

        // A new remote session also succeeds immediately now that the grant pause is cleared.
        assertFalse(blockedSession.call(PhoneToolCatalog.SCREEN).isError())
        blockedSession.close()
    }

    @Test fun remotePhoneLinkSessionCannotLiftStandingGrantPauseUntilOwnerResumesOnPhone() {
        assertTrue(grant.setPaused(true))
        val link = link()

        // Try normal phone tool, update tool, and synthetic resume RPC/tool names from the remote side.
        for (tool in listOf(
            PhoneToolCatalog.SCREEN,
            PhoneToolCatalog.OPEN,
            PhoneLinkSession.UPDATE,
            "standingResume",
            "resume",
            "phone_resume",
        )) {
            val reply = link.call(tool)
            assertNull(tool, reply.work)
            assertTrue(tool, grant.isPaused())
        }
        val directRpc = link.dispatch(Json.write(mapOf("jsonrpc" to "2.0", "id" to 9, "method" to "standingResume")))
        assertNull(directRpc.work)
        assertTrue(grant.isPaused())
        assertEquals(0, launches.get())

        // Only the owner-only local resume controller on the phone lifts the pause.
        val controller = StandingGrantResumeController(grant, { false }) { false }
        assertEquals(StandingGrant.ResumeOutcome.RESUMED, controller.resumeFromOwner())
        assertFalse(grant.isPaused())
        assertFalse(link.call(PhoneToolCatalog.OPEN, mapOf("app" to "com.example.calculator")).isError())
        assertEquals(1, launches.get())
        link.close()
    }
}
