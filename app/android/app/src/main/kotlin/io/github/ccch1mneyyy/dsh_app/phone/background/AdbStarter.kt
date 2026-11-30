package io.github.ccch1mneyyy.dsh_app.phone.background

import android.content.Context

/** wirelessDebugging / paired / connected for the status Map. */
data class AdbStatus(
    val wirelessDebugging: Boolean?,
    val paired: Boolean,
    val connected: Boolean,
) {
    fun map(): Map<String, Any?> =
        mapOf("wirelessDebugging" to wirelessDebugging, "paired" to paired, "connected" to connected)
}

/** The self-ADB backend is unavailable in this product, including old settings. */
@Suppress("UNUSED_PARAMETER")
class AdbStarter(context: Context, onChanged: () -> Unit) {
    fun status() = AdbStatus(null, false, false)
    fun reason() = "Self-ADB is disabled"
    fun startPairing(): Map<String, Any?> = mapOf("ok" to false, "reason" to reason())
    fun pair(code: String, port: Int?): Map<String, Any?> = startPairing()
    internal fun isPublished(expected: PrivilegedChannel) = false
    fun connect(port: Int? = null, whenAvailable: (() -> Unit)? = null,
                mayStart: () -> Boolean = { true }): PrivilegedChannel? = null
    fun cancelUnwantedPending() = Unit
    fun disconnectIfCurrent(expected: PrivilegedChannel?) = Unit
    fun disconnect() = Unit
}
