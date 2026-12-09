package io.github.ccch1mneyyy.dsh_app.phone

import org.junit.Assert.*
import org.junit.Test

class SafetyGateTest {

    @Test fun freshPoliciesDefaultToWideLinkScopeWithEmptyPersonalDenyAndBuiltInBlocksStillEnforced() {
        val ordinary = "example.normal"
        val home = "example.launcher"
        val fresh = PhonePolicies(builtInPackages = listOf("example.calendar"))
        assertTrue(fresh.linkScopeConfirmed)
        assertTrue(fresh.denyPackages.isEmpty())
        // Local engine authorization is unchanged: only built-in / explicitly allowed packages.
        assertFalse(fresh.allows(ordinary))
        assertTrue(fresh.allows("example.calendar"))
        // Hong Kong link allows any installed package outside personal, built-in and launcher blocks.
        val link = fresh.forPhoneLink(setOf(home))
        assertTrue(link.allows(ordinary))
        assertTrue(link.allows("example.calendar"))
        assertFalse(link.allows(home))
        assertFalse(link.allows(null))
        assertFalse(link.allows("not a package"))
        for (pkg in SafetyRules.FIXED_DENY_PACKAGES) assertFalse(pkg, link.allows(pkg))
    }

    @Test fun readStoredPhonePoliciesUpgradesLegacyDefaultWhileKeepingDenyListAndPhase11Closures() {
        val defaults = PhonePolicies(builtInPackages = listOf("example.calendar"))
        val fresh = readStoredPhonePolicies(null, defaults)
        assertTrue(fresh.linkScopeConfirmed)
        assertTrue(fresh.denyPackages.isEmpty())

        // v1.4.6 saved policies without linkScopeVersion: upgrade to wide scope while preserving personal deny list.
        val legacy = Json.write(mapOf(
            "denyPackages" to listOf("example.store"),
            "linkScopeConfirmed" to false,
        ))
        val upgraded = readStoredPhonePolicies(legacy, defaults)
        assertTrue(upgraded.linkScopeConfirmed)
        assertEquals(listOf("example.store"), upgraded.denyPackages)

        // Phase 11 persisted closure (after a stale Flutter write dropped a blocked app) stays closed.
        val closedV2 = Json.write(mapOf(
            "denyPackages" to emptyList<String>(),
            "linkScopeConfirmed" to false,
            "linkScopeVersion" to PhoneControl.LINK_SCOPE_VERSION,
        ))
        val restored = readStoredPhonePolicies(closedV2, defaults)
        assertFalse(restored.linkScopeConfirmed)
    }

    @Test fun linkScopeRequiresNativeConfirmationOfTheListShown() {
        val ordinary = "example.normal"
        val privateApp = "example.private"
        val base = PhonePolicies(denyPackages = listOf(privateApp), builtInPackages = listOf("example.calendar"), linkScopeConfirmed = false)
        val spoofed = PhonePolicies.fromMap(mapOf("linkScopeConfirmed" to true), base)
        assertFalse(spoofed.forPhoneLink(emptySet()).allows(ordinary))
        assertNull(base.withLinkScopeConfirmation(listOf("example.stale")))
        assertNull(base.withLinkScopeConfirmation(emptyList()))
        val confirmed = checkNotNull(base.withLinkScopeConfirmation(listOf(privateApp)))
        assertTrue(confirmed.forPhoneLink(emptySet()).allows(ordinary))
        assertFalse(confirmed.forPhoneLink(emptySet()).allows(privateApp))
        val changed = PhonePolicies.fromMap(mapOf("denyPackages" to listOf(ordinary)), confirmed)
        assertFalse(changed.forPhoneLink(emptySet()).allows(ordinary))
        assertTrue(changed.forPhoneLink(emptySet()).allows(privateApp))
        val cleared = PhonePolicies.fromMap(mapOf("denyPackages" to SafetyRules.FIXED_DENY_PACKAGES.toList()), changed)
        assertTrue(cleared.denyPackages.isEmpty())
        assertTrue(cleared.linkScopeConfirmed)
        assertTrue(cleared.forPhoneLink(emptySet()).allows(ordinary))
        assertTrue(cleared.forPhoneLink(emptySet()).allows(privateApp))
        assertTrue(cleared.forPhoneLink(emptySet()).allows("example.calendar"))
        for (pkg in SafetyRules.FIXED_DENY_PACKAGES) assertFalse(pkg, cleared.forPhoneLink(emptySet()).allows(pkg))
    }

    @Test fun anEmptyPersonalListOpensEverythingButTheBuiltInBlocksInOneConfirmation() {
        val ordinary = "example.normal"
        val home = "example.launcher"
        val closed = PhonePolicies(builtInPackages = listOf("example.calendar"), linkScopeConfirmed = false)
        assertFalse(closed.forPhoneLink(setOf(home)).allows(ordinary))
        val opened = checkNotNull(closed.withLinkScopeConfirmation(emptyList()))
        assertTrue(opened.linkScopeConfirmed)
        val link = opened.forPhoneLink(setOf(home))
        assertTrue(link.allows(ordinary))
        assertTrue(link.allows("example.calendar"))
        assertFalse(link.allows(home))
        assertFalse(link.allows(null))
        assertFalse(link.allows("not a package"))
        for (pkg in SafetyRules.FIXED_DENY_PACKAGES) assertFalse(pkg, link.allows(pkg))
        // Without the launcher lookup the wide scope stays closed.
        assertFalse(opened.forPhoneLink(null).allows(ordinary))
        // A list saved after opening is shown again before the next confirmation, and blocks at once.
        val later = PhonePolicies.fromMap(mapOf("denyPackages" to listOf(ordinary)), opened)
        assertFalse(later.forPhoneLink(setOf(home)).allows(ordinary))
        assertNull(later.withLinkScopeConfirmation(emptyList()))
    }

    @Test fun aFlutterWriteFromAnOlderListCannotReopenAnAppBlockedSince() {
        val store = "example.store"
        val other = "example.other"
        val home = "example.launcher"
        // Opened with an empty list, then the store app was blocked in the native dialog.
        val opened = checkNotNull(PhonePolicies(builtInPackages = listOf("example.calendar"))
            .withLinkScopeConfirmation(emptyList()))
        val blocked = PhonePolicies.fromMap(mapOf("denyPackages" to listOf(store)), opened)
        assertTrue(blocked.linkScopeConfirmed)
        // The Flutter side still holds the list from before and writes it back with another change.
        val stale = blocked.withFlutterWrite(mapOf("denyPackages" to emptyList<String>(), "confirmMode" to "task"))
        assertFalse(stale.linkScopeConfirmed)
        val link = stale.forPhoneLink(setOf(home))
        assertFalse(link.allows(store))
        assertFalse(link.allows(other))
        assertTrue(link.allows("example.calendar"))
        // Writes that keep every blocked app, or only add to the list, leave the scope open.
        assertTrue(blocked.withFlutterWrite(mapOf("denyPackages" to listOf(store), "confirmMode" to "task")).linkScopeConfirmed)
        assertTrue(blocked.withFlutterWrite(mapOf("confirmMode" to "task")).linkScopeConfirmed)
        val added = blocked.withFlutterWrite(mapOf("denyPackages" to listOf(store, other)))
        assertTrue(added.linkScopeConfirmed)
        assertFalse(added.forPhoneLink(setOf(home)).allows(other))
        // Reopening needs the native dialog over the list as it is now.
        assertNull(stale.withLinkScopeConfirmation(listOf(store)))
        assertTrue(checkNotNull(stale.withLinkScopeConfirmation(emptyList())).linkScopeConfirmed)
    }

    private fun target(label: String = "打开", password: Boolean = false, secret: Boolean = false) =
        TargetInfo("s1", 1, "按钮", label, "example.app", "Example", password, secret, password || secret)

    private val ordinary = listOf("example.app", "other.app")
    private val builtIns = listOf("com.android.calendar", "com.android.deskclock")

    @Test fun legacyFlagsCannotUnlockProtectedScreensOrFields() {
        for (mode in ConfirmMode.entries) {
            val policy = PhonePolicies.fromMap(
                mapOf(
                    "allowedPackages" to (ordinary + SafetyRules.OWN_PACKAGE + SafetyRules.SYSTEM_PACKAGES),
                    "unlocks" to mapOf("systemPages" to true, "secretFields" to true, "ownApp" to true),
                ),
                PhonePolicies(confirmMode = mode),
            )
            assertEquals(mapOf("systemPages" to false, "secretFields" to false, "ownApp" to false),
                policy.toMap()["unlocks"])
            val tasks = PhoneTasks().apply { begin(); waive() }
            val gate = SafetyGate({ policy }, tasks, { null })
            fun rule(pkg: String, target: TargetInfo? = null) =
                (gate.checkWrite(WriteKind.TAP, target, pkg, null) as SafetyGate.Verdict.Refuse).rule
            assertEquals("own-app", rule(SafetyRules.OWN_PACKAGE))
            assertEquals("own-app", gate.checkOpen(SafetyRules.OWN_PACKAGE, null)?.rule)
            for (pkg in listOf("com.android.settings", "com.android.systemui")) {
                assertEquals("system-page", rule(pkg))
                assertEquals("system-page", gate.checkRead(pkg, null)?.rule)
            }
            for (field in listOf(target(password = true), target(secret = true))) {
                val verdict = gate.checkWrite(WriteKind.TYPE, field, "example.app", null, typed = "fixture-value")
                assertEquals("secret-field", (verdict as SafetyGate.Verdict.Refuse).rule)
                assertFalse(verdict.message.contains("fixture-value"))
            }
            val screen = ScreenSnapshot("s1", "private screen", "AI World", SafetyRules.OWN_PACKAGE)
            assertFalse(gate.filterScreen(screen).text.contains(screen.text))
        }
    }

    @Test fun packageListsAcceptValidAndroidNamesAndRejectMalformedEntries() {
        val packages = listOf("com.example.app", " org.example.app_2 ", "com.example.app", "one",
            "com..app", "com.app.", "1com.example", "com.example-app", "com.example app", "com/example/app", 42)
        val policy = PhonePolicies.fromMap(mapOf("allowedPackages" to packages, "denyPackages" to packages))
        val valid = listOf("com.example.app", "org.example.app_2")
        assertEquals(valid, policy.confirmEveryWritePackages)
        assertEquals(valid, policy.denyPackages)
    }

    @Test fun packageParserRejectsDigitLedLaterSegment() {
        val invalid = "com.1example.app"
        val parsed = PhonePolicies.fromMap(mapOf("allowedPackages" to listOf(invalid)))
        // Android application ID segments must start with a letter.
        assertFalse(parsed.allows(invalid))
    }

    @Test fun explicitAllowAndDenyApplyToReadsOpensAndWritesIncludingBuiltIns() {
        val defaults = PhonePolicies(builtInPackages = builtIns)
        var policy = defaults
        val gate = SafetyGate({ policy }, PhoneTasks(), { null })
        for (pkg in builtIns) {
            assertNull(gate.checkRead(pkg, null))
            assertNull(gate.checkOpen(pkg, null))
        }
        assertEquals("deny-list", gate.checkRead("com.example.app", null)?.rule)
        policy = PhonePolicies.fromMap(mapOf("allowedPackages" to listOf("com.example.app")), defaults)
        assertNull(gate.checkRead("com.example.app", null))
        assertNull(gate.checkOpen("com.example.app", null))
        val write = gate.checkWrite(WriteKind.TAP, null, "com.example.app", null) as SafetyGate.Verdict.Confirm
        assertEquals("every-write", write.reason)
        policy = PhonePolicies.fromMap(mapOf("denyPackages" to (builtIns + "com.example.app")), policy)
        for (pkg in builtIns + "com.example.app") {
            assertEquals("deny-list", gate.checkRead(pkg, null)?.rule)
            assertEquals("deny-list", gate.checkOpen(pkg, null)?.rule)
            assertEquals("deny-list",
                (gate.checkWrite(WriteKind.TAP, null, pkg, null) as SafetyGate.Verdict.Refuse).rule)
        }
    }

    @Test fun systemKeyCategoryBypassesAppDenyWhileOtherWritesStayBlocked() {
        val gate = SafetyGate({ PhonePolicies(denyPackages = listOf("com.example.blocked")) }, PhoneTasks(), { null })
        for (pkg in listOf("com.example.blocked", "com.example.unknown", "com.android.settings")) {
            assertNotNull(gate.checkRead(pkg, null))
            assertTrue(gate.checkWrite(WriteKind.TAP, null, pkg, null) is SafetyGate.Verdict.Refuse)
            // Core sends back, home, recents and shade through the same gate category.
            assertSame(SafetyGate.Verdict.Allow, gate.checkWrite(WriteKind.KEY, null, pkg, null))
        }
    }

    @Test fun handoffCauseComesOnlyFromHardRefusals() {
        assertEquals(HandoffCause.SECRET, HandoffCause.ofDecision("refused:secret-field"))
        assertEquals(HandoffCause.SYSTEM, HandoffCause.ofDecision("refused:system-page"))
        assertEquals(HandoffCause.DENY_LIST, HandoffCause.ofDecision("refused:deny-list"))
        for (d in listOf(null, "ok", "denied", "refused:no-gate", "refused:own-app", "secret-field")) {
            assertNull(d, HandoffCause.ofDecision(d))
        }
    }

    @Test fun askModePromptsForKnownAppsAndUserAddedAppsRequireEachWrite() {
        val tasks = PhoneTasks()
        tasks.begin()
        val gate = SafetyGate({ PhonePolicies(builtInPackages = ordinary, confirmEveryWritePackages = listOf("com.example.user")) }, tasks, { null })
        fun confirm(pkg: String, target: TargetInfo = target()) =
            gate.checkWrite(WriteKind.TAP, target.copy(packageName = pkg), pkg, null) as SafetyGate.Verdict.Confirm
        assertEquals("first-in-app", confirm("example.app").reason)
        tasks.approve("example.app")
        assertEquals("each-action", confirm("example.app").reason)
        assertTrue(confirm("example.app", target("发送")).reason.startsWith("sensitive:"))
        tasks.approve("com.example.user")
        repeat(2) { assertEquals("every-write", confirm("com.example.user").reason) }
    }

    @Test fun missingUserGateRefusesInsteadOfApproving() {
        val gate = SafetyGate({ PhonePolicies(builtInPackages = ordinary) }, PhoneTasks(), { null })
        val verdict = gate.checkWrite(WriteKind.TAP, target(), "example.app", null)
        val result = gate.resolve(verdict, SerialWorker.Scope()) as SafetyGate.Result.No
        assertEquals("refused:no-gate", result.decision)
        assertEquals(PhoneTasks.NO_CONFIRM_MESSAGE + "。", result.message)
    }

    @Test fun roundGrantAnswersOnlyTheSameAppAndKind() {
        val tasks = PhoneTasks()
        val owner = (tasks.begin() as PhoneTasks.Begin.Go).owner
        val gate = SafetyGate({ PhonePolicies(builtInPackages = ordinary) }, tasks, {
            object : UserGate {
                override fun confirm(request: ConfirmRequest): Decision {
                    assertEquals(owner.taskId, checkNotNull(request.owner).taskId)
                    return Decision.ALLOW_APP_FOR_TASK
                }
                override fun handoff(reason: String, timeoutMs: Long) = error("unexpected handoff")
                override fun status(text: String?) {}
            }
        })
        val first = gate.checkWrite(WriteKind.TAP, target("发送"), "example.app", "Example") as SafetyGate.Verdict.Confirm
        assertTrue(first.reason.startsWith("sensitive:"))
        assertEquals("confirmed-app", (gate.resolve(first, SerialWorker.Scope(), owner) as SafetyGate.Result.Go).decision)
        assertTrue(tasks.hasGrant("example.app", first.reason))
        // ASK mode does not waive a later action, even with a recorded grant.
        assertTrue(gate.checkWrite(WriteKind.TAP, target("发送"), "example.app", "Example") is SafetyGate.Verdict.Confirm)
        // 同类但另一个 app、同 app 但另一类动作仍要问。
        assertTrue(gate.checkWrite(WriteKind.TAP, target("发送"), "other.app", "Other") is SafetyGate.Verdict.Confirm)
        assertTrue(gate.checkWrite(WriteKind.TAP, target("删除"), "example.app", "Example") is SafetyGate.Verdict.Confirm)
        // 下一轮是新任务：重新询问。
        tasks.endTask(); tasks.begin()
        assertTrue(gate.checkWrite(WriteKind.TAP, target("发送"), "example.app", "Example") is SafetyGate.Verdict.Confirm)
    }

    @Test fun legacyAlwaysAllowAndConfirmModeDoNotGrantAccessOrWaiveQuestions() {
        val tasks = PhoneTasks().apply { begin(); waive() }
        val policy = PhonePolicies.fromMap(
            mapOf("confirmMode" to "always", "alwaysAllowEnabled" to true,
                "alwaysAllowPackages" to listOf("unknown.app", "example.app")),
            PhonePolicies(builtInPackages = ordinary, confirmMode = ConfirmMode.TASK),
        )
        val gate = SafetyGate({ policy }, tasks, { null })
        assertEquals(setOf("ask", "task"), ConfirmMode.entries.map { it.wire }.toSet())
        assertEquals(ConfirmMode.ASK, policy.confirmMode)
        assertFalse(gate.waived())
        assertEquals("deny-list", gate.checkRead("unknown.app", null)?.rule)
        for (label in listOf("打开", "发送")) {
            assertTrue(gate.checkWrite(WriteKind.TAP, target(label), "example.app", null) is SafetyGate.Verdict.Confirm)
        }
        assertTrue(gate.checkWrite(WriteKind.TAP_XY, null, "example.app", null,
            coordinate = PhoneAction.TapXY("s1", 1, 2)) is SafetyGate.Verdict.Confirm)
    }

    @Test fun filtersSensitiveImagesWithoutChangingOrdinaryScreens() {
        val gate = SafetyGate({ PhonePolicies(builtInPackages = ordinary) }, PhoneTasks(), { null })
        val plain = ScreenSnapshot("b1", "ordinary", "Example", "example.app", image = byteArrayOf(1, 2), imageMime = "image/png")
        assertSame(plain, gate.filterScreen(plain))
        for (text in listOf("«银行卡 ****1234»", "«身份证 ****1234»")) {
            val filtered = gate.filterScreen(plain.copy(text = text))
            assertNull(filtered.image)
            assertNull(filtered.imageMime)
            assertTrue(filtered.text.startsWith(text))
            assertTrue(filtered.text.length > text.length)
        }
        val refused = gate.filterScreen(plain.copy(packageName = SafetyRules.OWN_PACKAGE))
        assertNull(refused.image)
        assertFalse(refused.text.contains("ordinary"))
        val secure = gate.filterScreen(plain.copy(secure = true))
        assertNull(secure.image)
        assertFalse(secure.text.contains("ordinary"))
    }
    @Test fun unknownCoordinatesAlwaysAskEvenWhenATaskHasAnExistingGrant() {
        for (mode in ConfirmMode.entries) {
            val tasks = PhoneTasks().apply { begin(); waive(); approve("example.app") }
            val gate = SafetyGate({ PhonePolicies(builtInPackages = ordinary, confirmMode = mode) }, tasks, { null })
            val owner = checkNotNull(tasks.activeOwner())
            assertTrue(tasks.confirmIfCurrent(owner, pkg = "example.app",
                grant = PhoneTasks.grantKey("example.app", "tap_xy")))
            for (screen in PhoneScreen.entries) {
                val id = if (screen == PhoneScreen.MAIN) "s1" else "b1"
                for (gesture in PhoneAction.CoordinateGesture.entries) {
                    val action = PhoneAction.TapXY(id, 10, 20, gesture, 30, 40, 400)
                    val question = gate.checkWrite(WriteKind.TAP_XY, null, "example.app", "Example",
                        point = 10 to 20, coordinate = action, screen = screen) as SafetyGate.Verdict.Confirm
                    assertEquals("tap_xy", question.reason)
                    assertFalse(question.request.firstInApp)
                    assertFalse(question.request.allowRound)
                    if (screen == PhoneScreen.BACKGROUND) {
                        assertTrue(question.request.sentence.contains("这是最近后台截图的位置"))
                    }
                    for (pkg in listOf("blocked.app", "com.android.settings")) {
                        assertTrue(gate.checkWrite(WriteKind.TAP_XY, null, pkg, null,
                            coordinate = action, screen = screen) is SafetyGate.Verdict.Refuse)
                    }
                }
            }
        }
    }
}
