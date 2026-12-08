package io.github.ccch1mneyyy.dsh_app.phone

/**
 * One line when an open does not put its target in front.
 *
 * The line carries only package names and fixed tokens. Screen text, labels and
 * anything that is not a package-shaped token are dropped, so an account or a
 * page's contents cannot land in the record.
 *
 * `via` is the way the first start went out ([LaunchVia]); `trampoline` says whether the
 * OpenRelayActivity of a window start ran (`ran`), never came (`unrun`), or was not used
 * (`unused`); `resend` is the way of the one re-send, or `none`.
 */
internal object OpenFailRecord {
    fun line(
        targetPackage: String?,
        frontPackage: String?,
        overlayOnScreen: Boolean?,
        a11yConnected: Boolean,
        systemReturn: String,
        via: LaunchVia? = null,
        relayRan: Boolean? = null,
        resend: LaunchVia? = null,
    ): String? {
        val target = packageName(targetPackage)
        val front = packageName(frontPackage)
        if (target != null && front != null && target == front) return null
        return compose("open-fail", target, front, overlayOnScreen, a11yConnected, systemReturn, via, relayRan, resend)
    }

    /**
     * One line when the first start missed and the one re-send then put the target in front.
     * [frontPackage] is the app that was in front at the first check.
     */
    fun resentLine(
        targetPackage: String?,
        frontPackage: String?,
        overlayOnScreen: Boolean?,
        a11yConnected: Boolean,
        systemReturn: String,
        via: LaunchVia?,
        relayRan: Boolean?,
        resend: LaunchVia,
    ): String = compose("open-resent", packageName(targetPackage), packageName(frontPackage), overlayOnScreen,
        a11yConnected, systemReturn, via, relayRan, resend)

    private fun compose(
        kind: String,
        target: String?,
        front: String?,
        overlayOnScreen: Boolean?,
        a11yConnected: Boolean,
        systemReturn: String,
        via: LaunchVia?,
        relayRan: Boolean?,
        resend: LaunchVia?,
    ): String {
        val system = systemReturn.trim().takeIf { it in systemTokens } ?: "unknown"
        val trampoline = when (relayRan) {
            true -> "ran"
            false -> "unrun"
            null -> "unused"
        }
        return "$kind front=${front ?: "unknown"} overlay=${flag(overlayOnScreen)} " +
            "a11y=${if (a11yConnected) "yes" else "no"} system=$system target=${target ?: "unknown"} " +
            "via=${via?.token ?: "unknown"} trampoline=$trampoline resend=${resend?.token ?: "none"}"
    }

    private fun flag(value: Boolean?): String = when (value) {
        true -> "yes"
        false -> "no"
        null -> "unknown"
    }

    /** What the start call can report; anything else is written as unknown. */
    private val systemTokens = setOf("start-ok", "start-ok-review")

    /** Letter first and at least one dot, as Android package names are: a phone number or a code is not one. */
    private val packageShape = Regex("[A-Za-z][A-Za-z0-9_]*(\\.[A-Za-z0-9_]+)+")

    /** A package name, or null so that nothing else is recorded. */
    private fun packageName(raw: String?): String? {
        val text = raw?.trim() ?: return null
        if (text.length > 120 || !text.matches(packageShape)) return null
        return text
    }
}
