package io.github.ccch1mneyyy.dsh_app.phone

data class PhonePolicies(
    val denyPackages: List<String> = emptyList(),
    val confirmEveryWritePackages: List<String> = emptyList(),
    val builtInPackages: List<String> = emptyList(),
    val confirmMode: ConfirmMode = ConfirmMode.ASK,
    internal val linkScopeConfirmed: Boolean = false,
    internal val linkHomePackages: Set<String>? = null,
) {
    val unlocks = PhoneUnlocks()

    internal fun isDenied(pkg: String): Boolean =
        pkg in denyPackages || pkg in SafetyRules.FIXED_DENY_PACKAGES

    internal val wideLinkScope: Boolean get() = linkHomePackages != null && linkScopeConfirmed

    fun allows(pkg: String?): Boolean {
        if (pkg == null || isDenied(pkg) || pkg in linkHomePackages.orEmpty()) return false
        if (linkHomePackages != null) return pkg in builtInPackages || wideLinkScope && PACKAGE.matches(pkg)
        return pkg in builtInPackages || pkg in confirmEveryWritePackages
    }

    internal fun forPhoneLink(homePackages: Set<String>?) =
        copy(linkScopeConfirmed = linkScopeConfirmed && homePackages != null,
            linkHomePackages = homePackages.orEmpty())

    // The owner may open access with an empty personal list: the built-in blocks, this app and
    // protected system screens still apply. The dialog must have shown the current list.
    internal fun withLinkScopeConfirmation(shown: List<String>): PhonePolicies? =
        if (denyPackages == shown) copy(linkScopeConfirmed = true) else null

    // A write from the Flutter side may carry an older copy of the list. If it drops an app that is
    // blocked now, the wide link scope closes until the owner confirms the list again natively.
    internal fun withFlutterWrite(map: Map<*, *>?): PhonePolicies {
        val next = fromMap(map, this)
        return if (denyPackages.any { it !in next.denyPackages }) next.copy(linkScopeConfirmed = false) else next
    }

    fun toMap(): Map<String, Any?> = linkedMapOf(
        "denyPackages" to denyPackages,
        "allowedPackages" to confirmEveryWritePackages,
        "builtInPackages" to builtInPackages,
        "confirmMode" to confirmMode.wire,
        "unlocks" to unlocks.toMap(),
    )

    companion object {
        fun fromMap(map: Map<*, *>?, base: PhonePolicies = PhonePolicies()): PhonePolicies {
            fun list(key: String, keep: List<String>): List<String> {
                val raw = map?.get(key) as? List<*> ?: return keep
                return raw.mapNotNull { (it as? String)?.trim()?.takeIf { s -> PACKAGE.matches(s) } }.distinct()
            }
            val denied = list("denyPackages", base.denyPackages).filterNot(SafetyRules.FIXED_DENY_PACKAGES::contains)
            return base.copy(
                denyPackages = denied,
                linkScopeConfirmed = base.linkScopeConfirmed,
                confirmEveryWritePackages = list("allowedPackages", base.confirmEveryWritePackages),
                confirmMode = if (map?.containsKey("confirmMode") == true)
                    ConfirmMode.fromWire(map["confirmMode"] as? String) ?: ConfirmMode.ASK
                else base.confirmMode,
            )
        }

        // Android package names: every segment starts with a letter (same rule as app_rules_page.dart).
        private val PACKAGE = Regex("[A-Za-z][A-Za-z0-9_]*(\\.[A-Za-z][A-Za-z0-9_]*)+")
    }
}

/** Fixed native restrictions. Older persisted or incoming flags cannot lift them. */
class PhoneUnlocks {
    val systemPages = false
    val secretFields = false
    val ownApp = false
    val any = false

    fun toMap(): Map<String, Boolean> = mapOf(
        "systemPages" to systemPages, "secretFields" to secretFields, "ownApp" to ownApp,
    )
}

enum class ConfirmMode(val wire: String) {
    /** 每次都询问 (default): first step in each app, sensitive words, every-write apps, tap_xy. */
    ASK("ask"),

    /** 本轮允许 = 本轮不再询问: the same 本轮允许 button waives the rest of this turn. */
    TASK("task");

    companion object {
        fun fromWire(value: String?): ConfirmMode? = entries.firstOrNull { it.wire == value }
    }
}

/**
 * Fixed safety rules that are not the overlay's own UI. Native and not configurable: the defence
 * against prompt injection is here, not in AGENTS.md (a web page saying "transfer money" can fool
 * the model, not this code). Public so the screen reader can mark `⚠` with the same word list.
 */
object SafetyRules {
    const val OWN_PACKAGE = "io.github.tianchaodaxing_beep.aiworld_phone"

    internal val FIXED_DENY_PACKAGES = setOf(
        // payment
        "com.eg.android.AlipayGphone", "com.unionpay", "com.chinatelecom.bestpayclient", "com.jd.jrapp",
        "cn.gov.pbc.dcep", "com.paypal.android.p2pmobile", "com.mybank.android.phone", "com.webank.wemoney",
        // banks
        "com.icbc", "com.chinamworld.main", "com.android.bankabc", "com.chinamworld.bocmbci", "com.bankcomm.Bankcomm",
        "cmb.pb", "com.cmbchina.ccd.pluto.cmbActivity", "com.yitong.mbank.psbc", "cn.com.spdb.mobilebank.per",
        "cn.com.cmbc.newmbank", "com.ecitic.bank.mobile", "com.cebbank.mobile.cemb", "com.pingan.paces.ccms",
        "com.cgbchina.xpt", "com.bankofbeijing.mobilebanking",
        // brokers
        "com.hexin.plat.android", "com.eastmoney.android.berlin", "com.lphtsccft", "com.xueqiu.android",
        "cn.futu.trader", "com.tigerbrokers.stock",
        // Device wallets, account centres and dedicated billing components.
        "com.google.android.apps.walletnfcrel", "com.google.android.apps.nbu.paisa.user",
        "com.huawei.wallet", "com.huawei.hwid",
        "com.mipay.wallet", "com.miui.tsmclient", "com.xiaomi.account",
        "com.finshell.wallet", "com.coloros.wallet", "com.heytap.usercenter", "com.oplus.account", "com.oplus.pay",
        "com.vivo.wallet", "com.bbk.account",
        "com.hihonor.wallet", "com.hihonor.id",
        "com.samsung.android.spay", "com.osp.app.signin", "com.sec.android.app.billing",
    )

    /**
     * The word that makes tapping [label] sensitive, or null. Delegates to [SensitiveWords] (shared
     * with the screen reader's `⚠` marks) so what is marked is exactly what gets confirmed.
     */
    fun sensitiveWord(label: String?, viewId: String? = null): String? = SensitiveWords.confirmHit(label, viewId)

    /** An input the agent must never fill unless the person allowed it ([PhoneUnlocks.secretFields]). */
    fun isSecret(label: String?, viewId: String? = null): Boolean = SensitiveWords.secretHit(label, null, viewId) != null

    /** A password / code input: refused while locked, its typed value masked everywhere once allowed. */
    fun isSecretTarget(t: TargetInfo?): Boolean =
        t != null && (t.isPassword || t.isSecretField || (t.isEditable && isSecret(t.label, t.viewId)))

    /** What a typed secret shows as in the log, the status line and a confirmation. */
    const val MASK = "••••"

    /**
     * System pages where the agent may read but never act: settings (accessibility, device admin,
     * developer options live there), permission controllers, package installers, OEM security
     * centres, and SystemUI (quick settings, the notification shade with our own confirm buttons,
     * the lock screen). The contract gives us packages, not pages, so the whole app counts.
     */
    val SYSTEM_PACKAGES = setOf(
        "com.android.settings",
        "com.android.systemui",
        "com.android.permissioncontroller", "com.google.android.permissioncontroller",
        "com.android.packageinstaller", "com.google.android.packageinstaller", "com.miui.packageinstaller",
        "com.android.settings.intelligence",
        "com.miui.securitycenter", "com.miui.securityadd", "com.miui.securitycore",
        "com.coloros.safecenter", "com.oplus.safecenter", "com.coloros.securitypermission", "com.oplus.securitypermission",
        "com.vivo.permissionmanager", "com.iqoo.secure",
        "com.huawei.systemmanager", "com.hihonor.systemmanager", "com.huawei.security", "com.hihonor.security",
        "com.samsung.android.lool", "com.samsung.android.sm", "com.samsung.accessibility",
        "com.google.android.marvin.talkback",
        "com.android.keychain", "com.android.vpndialogs", "com.android.certinstaller",
    )

    fun isSystemPackage(pkg: String?): Boolean = pkg != null && pkg in SYSTEM_PACKAGES

    fun quoteText(text: String, max: Int = 60): String {
        val t = text.replace('\n', ' ').trim()
        return if (t.length <= max) t else t.take(max) + "…"
    }
}

/** The kinds of writes the gate distinguishes. */
enum class WriteKind { TAP, LONG_TAP, TYPE, TAP_XY, SCROLL, KEY }

/**
 * Applies the safety rules to one action and asks the person when a rule says so, through [gate]
 * (`PhoneRegistry.gate()`: the overlay, else the heads-up notification). Plain Kotlin; the
 * calling worker passes its [SerialWorker.Scope] so waiting for the person isn't charged
 * to the action's time budget.
 */
class SafetyGate(
    private val policies: () -> PhonePolicies,
    private val tasks: PhoneTasks,
    private val gate: () -> UserGate?,
    private val ownPackage: String = SafetyRules.OWN_PACKAGE,
    private val uiText: PhoneUiText = PhoneUiText.DEFAULT,
    private val standingGrant: () -> Boolean = { false },
) {
    sealed interface Verdict {
        object Allow : Verdict
        data class Standing(val pkg: String?, val input: Boolean = false) : Verdict
        class Refuse(val message: String, val rule: String) : Verdict
        class Confirm(
            val request: ConfirmRequest,
            val packageName: String?,
            val reason: String,
            /** This step only: no 本轮允许 offer. */
            internal val onlyOnce: Boolean = false,
            /** 本轮 allow key (app + kind); null when this question offers no round grant. */
            internal val grant: String? = null,
        ) : Verdict
    }

    /** The outcome of asking (or of not needing to ask). */
    sealed interface Result {
        /** [decision] null when no question was needed. */
        class Go(val decision: String) : Result
        class No(val message: String, val decision: String) : Result
    }

    // l10n:keep agent safety result
    fun labelOf(pkg: String?, appLabel: String?) = appLabel ?: pkg ?: "当前应用"

    /** Reads (screen, collect, the screen attached to results): own app and deny list refuse. */
    fun checkRead(pkg: String?, appLabel: String?): Verdict.Refuse? = checkRead(policies(), pkg, appLabel)

    /** Shares the caller's final result snapshot with screen filtering; per-page gates stay live. */
    internal fun checkReadSources(p: PhonePolicies, packages: Iterable<String?>): Verdict.Refuse? =
        packages.firstNotNullOfOrNull { checkRead(p, it, null) }

    private fun checkRead(p: PhonePolicies, pkg: String?, appLabel: String?): Verdict.Refuse? {
        if (pkg == ownPackage || pkg == "$ownPackage.test") return Verdict.Refuse(OWN_APP, "own-app")
        if (SafetyRules.isSystemPackage(pkg)) return Verdict.Refuse(denied(labelOf(pkg, appLabel)), "system-page")
        if (!p.allows(pkg)) {
            // l10n:keep agent safety result
            val message = when {
                p.linkHomePackages != null -> "当前应用不在香港链路可操作范围内。"
                pkg in SafetyRules.FIXED_DENY_PACKAGES -> "该应用在内置不碰名单中，请本人操作。"
                else -> denied(labelOf(pkg, appLabel))
            }
            return Verdict.Refuse(message, "deny-list")
        }
        return null
    }

    /** Opening an app (main or background screen). */
    fun checkOpen(pkg: String, appLabel: String?): Verdict.Refuse? = checkRead(pkg, appLabel)

    /**
     * One write on a screen. [target] is the resolved element (null for tap_xy / key / scroll
     * without an element); [pkg] is the app in front of that screen.
     */
    fun checkWrite(
        kind: WriteKind,
        target: TargetInfo?,
        pkg: String?,
        appLabel: String?,
        typed: String? = null,
        submit: Boolean = false,
        point: Pair<Int, Int>? = null,
        coordinate: PhoneAction.TapXY? = null,
        screen: PhoneScreen = PhoneScreen.MAIN,
        visual: VisualTarget? = null,
    ): Verdict {
        if (kind == WriteKind.KEY) return Verdict.Allow // back / home / recents / shade: always a way out (upstream rule)
        val p = policies()
        checkRead(p, pkg, appLabel)?.let { return it }
        val targetPkg = target?.packageName
        if (targetPkg != null && targetPkg != pkg) {
            checkRead(p, targetPkg, target?.appLabel)?.let { return it }
        }
        val secret = SafetyRules.isSecretTarget(target)
        if (secret) {
            // l10n:keep agent safety result
            return Verdict.Refuse("密码 / 验证码 / 支付框不代填也不代点。请 handoff 让用户输入。", "secret-field")
        }
        // The hard rules above apply even after a task approval.
        val eligibleVisual = kind == WriteKind.TAP_XY && coordinate != null && eligibleCoordinate(coordinate, visual, p)
        val unknownTap = p.wideLinkScope && when (kind) {
            WriteKind.TAP, WriteKind.LONG_TAP -> target?.label.isNullOrBlank()
            WriteKind.TAP_XY -> visual?.target?.label.isNullOrBlank()
            else -> false
        }
        val forceOnce = kind == WriteKind.TAP_XY && !eligibleVisual || unknownTap
        val everyWrite = pkg != null && pkg in p.confirmEveryWritePackages
        val firstInApp = !forceOnce && !everyWrite && (pkg == null || !tasks.isApproved(pkg))
        val word = if (kind == WriteKind.TAP || kind == WriteKind.LONG_TAP || kind == WriteKind.TAP_XY) SafetyRules.sensitiveWord(target?.label, target?.viewId) else null
        val reason = when {
            kind == WriteKind.TAP_XY && forceOnce -> "tap_xy"
            unknownTap -> "unknown-target"
            kind == WriteKind.TYPE && submit -> "submit"
            word != null -> "sensitive:$word"
            everyWrite -> "every-write"
            firstInApp -> "first-in-app"
            else -> "each-action"
        }
        val ordinary = !forceOnce && !everyWrite && word == null
        val standing = standingGrant()
        val requireSubmitConfirmation = submit && (standing || p.wideLinkScope)
        if (ordinary && standing && !submit) return Verdict.Standing(pkg, kind == WriteKind.TYPE)
        val requireFirstInApp = p.wideLinkScope && firstInApp && pkg !in p.builtInPackages
        if (ordinary && !requireSubmitConfirmation && !requireFirstInApp && taskWaived(p)) return Verdict.Allow
        val actionApp = appLabel ?: pkg ?: uiText.get("phone_current_app", "当前应用") // l10n:keep test default
        val action = describe(kind, target, actionApp, if (secret) SafetyRules.MASK else typed, submit, point, coordinate) +
            if (kind == WriteKind.TAP_XY && screen == PhoneScreen.BACKGROUND)
                uiText.get("phone_confirm_background_coordinate", "。这是最近后台截图的位置，请核对目标。此确认卡不含原截图。") else "" // l10n:keep test default
        val sentence = if (reason == "first-in-app") uiText.get("phone_confirm_first_app", "允许 AI世界手机端 在本任务中操作「%1\$s」？第一步：%2\$s", actionApp, action) else action // l10n:keep test default
        return Verdict.Confirm(
            ConfirmRequest(sentence = sentence, appLabel = appLabel ?: pkg, packageName = pkg, firstInApp = firstInApp,
                allowRound = p.confirmMode == ConfirmMode.TASK && ordinary && !requireSubmitConfirmation),
            pkg,
            reason,
            onlyOnce = requireSubmitConfirmation,
            grant = PhoneTasks.grantKey(pkg, reason),
        )
    }

    /** A driver proof never waives sensitive, per-write or non-tap policy. */
    private fun eligibleCoordinate(action: PhoneAction.TapXY, visual: VisualTarget?, policy: PhonePolicies): Boolean {
        if (action.gesture != PhoneAction.CoordinateGesture.TAP || visual == null) return false
        val target = visual.target
        return target.screenId == action.screenId && target.packageName == visual.scope.packageName &&
            !SafetyRules.isSecretTarget(target) && SafetyRules.sensitiveWord(target.label, target.viewId) == null &&
            visual.scope.packageName !in policy.confirmEveryWritePackages
    }

    /** App grants do not fill this slot; a task/global waiver skips the question. */
    fun checkVisual(action: PhoneAction.TapXY, visual: VisualTarget, owner: PhoneTasks.Owner): Verdict {
        val t = visual.target
        val ordinary = checkWrite(WriteKind.TAP_XY, t, t.packageName, t.appLabel,
            coordinate = action, point = action.x to action.y, screen = visual.scope.screen, visual = visual)
        if (ordinary is Verdict.Refuse || ordinary is Verdict.Standing) return ordinary
        if (ordinary is Verdict.Confirm && ordinary.reason == "tap_xy") return ordinary
        if (policies().confirmMode == ConfirmMode.ASK) return ordinary
        if (taskWaived(policies()) || tasks.hasVisualGrant(owner, visual.scope)) return Verdict.Allow
        val app = labelOf(visual.scope.packageName, t.appLabel)
        val sentence = if (visual.scope.screen == PhoneScreen.MAIN)
            uiText.get("phone_confirm_visual_main", "允许本任务在「%1\$s」当前窗口内，对明确识别的普通目标使用截图点击？未知或敏感目标仍逐次确认。", app) // l10n:keep test default
        else uiText.get("phone_confirm_visual_background", "允许本任务在「%1\$s」当前后台任务范围内，对明确识别的普通目标使用截图点击？未知或敏感目标仍逐次确认；本卡不含原截图。", app) // l10n:keep test default
        return Verdict.Confirm(ConfirmRequest(sentence, t.appLabel ?: t.packageName, t.packageName,
            firstInApp = false, allowRound = false, visualScope = visual.scope), t.packageName, "first-visual")
    }

    /** Display status. Each action still applies its own eligibility and hard rules. */
    fun waived(p: PhonePolicies = policies()): Boolean = standingGrant() || taskWaived(p)

    internal fun taskWaived(p: PhonePolicies = policies()): Boolean =
        p.confirmMode == ConfirmMode.TASK && tasks.isWaived

    /**
     * A plain confirmation the core needs outside [checkWrite] (moving an app to the background
     * screen, or an unknown intent handler). 本轮允许 answers the same app and kind for this turn.
     */
    fun confirmation(sentence: String, pkg: String?, appLabel: String?, reason: String): Verdict {
        val p = policies()
        if (reason == "move-to-background" && standingGrant() && pkg != null &&
            pkg !in p.confirmEveryWritePackages && checkRead(p, pkg, appLabel) == null) return Verdict.Standing(pkg)
        if (taskWaived(p)) return Verdict.Allow
        val request = ConfirmRequest(sentence = sentence, appLabel = appLabel ?: pkg, packageName = pkg,
            firstInApp = false, allowRound = p.confirmMode == ConfirmMode.TASK)
        return Verdict.Confirm(request, pkg, reason, grant = PhoneTasks.grantKey(pkg, reason))
    }

    /** Independent operation consent only; callers must check target/policy hard rules first.
     * This never grants authority over a new target or waives subsequent checks.
     */
    internal fun confirmationOnce(sentence: String, pkg: String?, appLabel: String?, reason: String): Verdict =
        Verdict.Confirm(ConfirmRequest(sentence = sentence, appLabel = appLabel ?: pkg,
            packageName = pkg, firstInApp = false, allowRound = false), pkg, reason, onlyOnce = true)

    /** Resolves a verdict, asking the person if needed. InterruptedException means stop. */
    fun resolve(verdict: Verdict, scope: SerialWorker.Scope, owner: PhoneTasks.Owner? = null): Result = when (verdict) {
        Verdict.Allow -> Result.Go("allowed")
        is Verdict.Standing -> Result.Go(StandingGrant.REASON)
        is Verdict.Refuse -> Result.No(verdict.message, "refused:${verdict.rule}")
        is Verdict.Confirm -> ask(verdict, scope, owner)
    }

    private fun ask(v: Verdict.Confirm, scope: SerialWorker.Scope, admittedOwner: PhoneTasks.Owner?): Result {
        val g = gate() ?: return Result.No(PhoneTasks.NO_CONFIRM_MESSAGE + "。", "refused:no-gate")
        val owner = admittedOwner ?: tasks.activeOwner() ?: return stopped()
        val decision = scope.userWait { g.confirm(v.request.copy(owner = owner)) }
        // A real tap is not authority over a task that replaced the one being asked about.
        if (!tasks.isCurrent(owner)) return stopped()
        if (v.onlyOnce && decision != Decision.ALLOW_ONCE && decision != Decision.DENY &&
            decision != Decision.STOP && decision != Decision.UNAVAILABLE)
            return Result.No("确认返回了本请求不提供的权限，未继续操作；不要自动重试。", "denied") // l10n:keep
        if (v.request.visualScope != null && decision == Decision.ALLOW_APP_FOR_TASK)
            return Result.No("确认返回了本请求不提供的权限，未继续操作；不要自动重试。", "denied") // l10n:keep
        return when (decision) {
            Decision.ALLOW_VISUAL_FOR_TASK -> {
                val visual = v.request.visualScope
                if (visual != null && tasks.confirmVisualIfCurrent(owner, visual)) Result.Go("confirmed-visual") else stopped()
            }
            Decision.ALLOW_ONCE -> if (tasks.confirmIfCurrent(owner)) Result.Go("confirmed") else stopped()
            Decision.ALLOW_APP_FOR_TASK -> {
                // 本轮允许: record this app + kind for the rest of the turn (or waive it in 本任务免确认 mode).
                val pkg = v.packageName
                val approved = pkg?.takeUnless { it in policies().confirmEveryWritePackages }
                val waive = policies().confirmMode == ConfirmMode.TASK
                if (tasks.confirmIfCurrent(owner, pkg = approved, waiveTask = waive, grant = v.grant))
                    Result.Go("confirmed-app") else stopped()
            }
            Decision.DENY -> Result.No(PhoneTasks.CANCELLED_MESSAGE + "。", "denied")
            Decision.STOP -> {
                tasks.stopIfCurrent(owner, "用户在确认时选择了停止")
                Result.No(PhoneTasks.STOPPED_MESSAGE + "。", "stopped")
            }
            Decision.UNAVAILABLE -> Result.No(PhoneTasks.NO_CONFIRM_MESSAGE + "。", "refused:no-gate")
        }
    }

    private fun stopped() = Result.No(PhoneTasks.STOPPED_MESSAGE + "。", "stopped")

    /**
     * The screen the model gets back: replaced by a one-line refusal for DSH itself, deny-listed
     * apps and secure windows. Images go with the text they belong to; a screen with a bank card or
     * ID number (masked in the text) keeps its text but loses the image.
     */
    fun filterScreen(s: ScreenSnapshot): ScreenSnapshot = filterScreen(s, policies())

    internal fun filterScreen(s: ScreenSnapshot, p: PhonePolicies): ScreenSnapshot {
        val foregroundRefusal = checkRead(p, s.packageName, s.appLabel)
        val sourceRefusal = s.readPackages.firstNotNullOfOrNull { checkRead(p, it, null) }
        val refusal = when {
            foregroundRefusal != null -> foregroundRefusal.message
            sourceRefusal != null -> sourceRefusal.message
            // l10n:keep agent safety result
            s.secure -> "安全窗口（禁止截屏 / 读取）。要操作请 handoff。"
            s.image != null && s.imageReadPackages.any { checkRead(p, it, null) != null } ->
                // l10n:keep agent safety result
                return s.copy(text = s.text + "\n提示：截图范围包含当前不允许读取的应用，这次没有附截图。", image = null, imageMime = null)
            // l10n:keep agent safety result
            s.image != null && ("«银行卡" in s.text || "«身份证" in s.text) ->
                // l10n:keep agent safety result
                return s.copy(text = s.text + "\n提示：本屏有银行卡号或身份证号，这次没有附截图。", image = null, imageMime = null)
            else -> return s
        }
        val app = s.appLabel?.takeIf { p.linkHomePackages == null }?.let { " · $it" } ?: ""
        // l10n:keep agent safety result
        return s.copy(text = "屏幕 ${s.id}$app\n$refusal", image = null, imageMime = null, focus = null,
            appLabel = s.appLabel.takeIf { p.linkHomePackages == null },
            packageName = s.packageName.takeIf { p.linkHomePackages == null })
    }

    private fun describe(kind: WriteKind, t: TargetInfo?, app: String, typed: String?, submit: Boolean, point: Pair<Int, Int>?, coordinate: PhoneAction.TapXY?): String {
        val label = t?.label?.takeIf { it.isNotBlank() }?.let { SafetyRules.quoteText(it, 30) } ?: t?.role?.let(uiText::role) ?: uiText.get("phone_confirm_element", "元素") // l10n:keep test default
        return when (kind) {
            WriteKind.TAP -> uiText.get("phone_confirm_tap", "在「%1\$s」点「%2\$s」", app, label) // l10n:keep test default
            WriteKind.LONG_TAP -> uiText.get("phone_confirm_long_tap", "在「%1\$s」长按「%2\$s」", app, label) // l10n:keep test default
            WriteKind.TYPE -> uiText.get("phone_confirm_type", "在「%1\$s」的「%2\$s」输入：\"%3\$s\"", app, label, if (typed == SafetyRules.MASK) typed else SafetyRules.quoteText(typed ?: "")) + if (submit) uiText.get("phone_confirm_submit", "，然后发送 / 提交") else "" // l10n:keep test default
            WriteKind.TAP_XY -> when (coordinate?.gesture) {
                PhoneAction.CoordinateGesture.LONG -> uiText.get("phone_confirm_coordinate_long", "在「%1\$s」长按截图位置 (%2\$s, %3\$s)", app, point?.first.toString(), point?.second.toString())
                PhoneAction.CoordinateGesture.SWIPE -> uiText.get("phone_confirm_coordinate_swipe", "在「%1\$s」从 (%2\$d,%3\$d) 滑动到 (%4\$d,%5\$d)，%6\$d 毫秒", app, coordinate.x, coordinate.y, coordinate.x2 ?: -1, coordinate.y2 ?: -1, coordinate.durationMs)
                else -> uiText.get("phone_confirm_tap_xy", "在「%1\$s」点截图上的位置 (%2\$s, %3\$s)", app, point?.first.toString(), point?.second.toString())
            } // l10n:keep test defaults
            WriteKind.SCROLL -> uiText.get("phone_confirm_scroll", "在「%1\$s」滚动", app) // l10n:keep test default
            WriteKind.KEY -> uiText.get("phone_confirm_key", "按系统键") // l10n:keep test default
        }
    }

    companion object {
        // l10n:keep agent safety result
        const val OWN_APP = "这是 AI世界手机端 自己的界面，不读取也不操作。"
        fun denied(app: String) =
            // l10n:keep agent safety result
            "「$app」默认不碰（银行、券商、支付类）。要用就 handoff 给用户，或让用户在 设置 → 手机操控 → 应用名单 里解除。"
    }
}
