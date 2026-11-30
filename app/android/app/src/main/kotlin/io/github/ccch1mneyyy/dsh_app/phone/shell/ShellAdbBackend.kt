package io.github.ccch1mneyyy.dsh_app.phone.shell

import android.content.Context

@Suppress("UNUSED_PARAMETER")
internal class ShellAdbBackend(context: Context, onChanged: () -> Unit) {
    fun status(): Map<String, Any?> = mapOf("paired" to false)
    fun startPairing(): Map<String, Any?> = unavailable()
    fun pair(code: String, port: Int?, wanted: () -> Boolean): Map<String, Any?> = unavailable()
    fun connect(port: Int?, wanted: () -> Boolean): ShellConnection = ShellConnection(errorCode = "disabled")
    fun disconnect() = Unit

    private fun unavailable(): Map<String, Any?> = mapOf("ok" to false, "errorCode" to "disabled")
}
