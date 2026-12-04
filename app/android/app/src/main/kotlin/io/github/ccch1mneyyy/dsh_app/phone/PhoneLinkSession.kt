package io.github.ccch1mneyyy.dsh_app.phone

import java.util.UUID

/** One authenticated SSH channel owns at most one native task. Wire metadata cannot claim it. */
internal class PhoneLinkSession(
    private val clock: () -> Long,
    private val admit: (McpServer.Dispatch.Call, PhoneCaller, PhoneLinkSession) -> PhoneCallWork,
    private val end: (String, String) -> Unit,
) {
    val id = UUID.randomUUID().toString()
    private val sessionId = "phone-link:$id"
    @Volatile private var deadline = Long.MAX_VALUE
    @Volatile private var closed = false
    private var admitted = false
    private var busy = false

    fun live(): Boolean = !closed && clock() < deadline

    fun dispatch(line: String): Reply {
        if (!live()) return Reply(null)
        return when (val request = server.dispatch(line)) {
            McpServer.Dispatch.None -> Reply(null)
            is McpServer.Dispatch.Reply -> Reply(request.line)
            is McpServer.Dispatch.Call -> {
                if (request.name !in names) return Reply(McpServer.error(
                    request.id, McpServer.METHOD_NOT_FOUND, "Tool unavailable over phone link"))
                if (request.name == UPDATE && request.args.isNotEmpty()) return Reply(McpServer.error(
                    request.id, McpServer.INVALID_PARAMS, "update_check_now takes no arguments"))
                if (busy) return Reply(McpServer.error(request.id, -32000, "Phone link already has an active call"))
                val first = !admitted
                if (first) deadline = clock() + MAX_TASK_MS
                val caller = PhoneCaller(sessionId, id, UUID.randomUUID().toString(), runLifecycle = 1)
                val work = admit(request, caller, this)
                admitted = true
                busy = true
                Reply(null, work, first, request.name == UPDATE, request.id)
            }
            is McpServer.Dispatch.RunEnd, is McpServer.Dispatch.Skills -> Reply(null)
        }
    }

    fun finish() {
        busy = false
    }

    /** Seal before cleanup. The body can never acquire a replacement lease. */
    fun close() {
        if (closed) return
        closed = true
        if (admitted) end(sessionId, id)
    }

    data class Reply(
        val line: String?,
        val work: PhoneCallWork? = null,
        val first: Boolean = false,
        val update: Boolean = false,
        val requestId: Any? = null,
    )

    companion object {
        const val MAX_TASK_MS = 30 * 60 * 1000L
        const val UPDATE = "update_check_now"
        private val excluded = setOf(PhoneToolCatalog.ANDROID_SHELL, PhoneToolCatalog.DIAGNOSTICS, PhoneToolCatalog.CLIPBOARD)
        private val tools = PhoneToolCatalog.listJson().filterNot { it["name"] in excluded } +
            PhoneToolCatalog.Tool(UPDATE, "Check the signed update manifest and present Android's installer for manual approval if an update is available.",
                emptyMap(), emptyList()).toJson()
        private val names = tools.mapNotNull { it["name"] as? String }.toSet()
        private val server = McpServer(tools, { _, _, _ -> error("Use the native task admission") })
    }
}
