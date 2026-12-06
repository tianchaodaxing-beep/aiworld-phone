package io.github.ccch1mneyyy.dsh_app.phone

/**
 * One line when an open does not put its target in front.
 *
 * The line carries only package names and fixed tokens. Screen text, labels and
 * anything that is not a package-shaped token are dropped, so an account or a
 * page's contents cannot land in the record.
 */
internal object OpenFailRecord {
    fun line(
        targetPackage: String?,
        frontPackage: String?,
        overlayOnScreen: Boolean?,
        a11yConnected: Boolean,
        systemReturn: String,
    ): String? {
        val target = token(targetPackage)
        val front = token(frontPackage)
        if (target != null && front != null && target == front) return null
        val system = token(systemReturn) ?: "unknown"
        return "open-fail front=${front ?: "unknown"} overlay=${flag(overlayOnScreen)} " +
            "a11y=${if (a11yConnected) "yes" else "no"} system=$system target=${target ?: "unknown"}"
    }

    private fun flag(value: Boolean?): String = when (value) {
        true -> "yes"
        false -> "no"
        null -> "unknown"
    }

    /** A package name or one of our own tokens. Anything else is not recorded. */
    private fun token(raw: String?): String? {
        val text = raw?.trim() ?: return null
        if (text.length !in 1..120) return null
        if (!text.matches(Regex("[A-Za-z0-9._:-]+"))) return null
        return text
    }
}
