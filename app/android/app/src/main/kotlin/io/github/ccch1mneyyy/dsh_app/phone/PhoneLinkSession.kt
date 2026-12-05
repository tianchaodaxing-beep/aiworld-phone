package io.github.ccch1mneyyy.dsh_app.phone

import java.util.UUID

/** One authenticated SSH channel owns at most one native task. Wire metadata cannot claim it. */
internal class PhoneLinkSession(
    private val clock: () -> Long,
    private val admit: (McpServer.Dispatch.Call, PhoneCaller, Task) -> PhoneCallWork,
    private val end: (String, String) -> Unit,
    private val grant: StandingGrant? = null,
    private val mayRenew: (Task) -> Boolean = { true },
) {
    val id = UUID.randomUUID().toString()
    private var current: Task? = null
    private var closed = false

    class Task internal constructor(
        val id: String,
        private val until: Long,
        private val clock: () -> Long,
        private val grant: StandingGrant?,
    ) {
        val sessionId = "phone-link:$id"
        val lease = grant?.current()
        @Volatile private var retired = false
        var busy = false

        fun live(): Boolean = !retired && clock() < until && (lease == null || grant?.valid(lease) == true)
        fun standing(): Boolean = lease != null && live()
        fun record(tool: String, pkg: String?, input: Boolean): Boolean =
            lease?.let { live() && grant?.record(it, tool, pkg, input) == true } == true
        fun expired(): Boolean = clock() >= until
        internal fun retire() { retired = true }
    }

    /** A peer may remain connected across standing-grant tasks, never across ordinary expiry. */
    fun live(): Boolean = !closed && (current?.let { it.lease != null || it.live() } != false)

    fun taskLive(id: String?): Boolean = current?.let { it.id == id && it.live() } == true

    fun refreshGrant() {
        val task = current ?: return
        if (task.lease !== grant?.current()) retire(task)
    }

    fun expire(task: Task): Boolean {
        if (current !== task || !task.expired()) return false
        if (task.lease == null || !mayRenew(task)) {
            close()
            return true
        }
        retire(task)
        return false
    }

    fun dispatch(line: String): Reply {
        if (!live()) return Reply(null)
        refreshGrant()
        current?.let(::expire)
        if (closed) return Reply(null)
        return when (val request = server.dispatch(line)) {
            McpServer.Dispatch.None -> Reply(null)
            is McpServer.Dispatch.Reply -> Reply(request.line)
            is McpServer.Dispatch.Call -> {
                if (request.name !in names) return Reply(McpServer.error(
                    request.id, McpServer.METHOD_NOT_FOUND, "Tool unavailable over phone link"))
                if (request.name == UPDATE && request.args.isNotEmpty()) return Reply(McpServer.error(
                    request.id, McpServer.INVALID_PARAMS, "update_check_now takes no arguments"))
                if (current?.busy == true) return Reply(McpServer.error(request.id, -32000, "Phone link already has an active call"))
                val first = current == null
                if (first && grant?.isPaused() == true) return Reply(McpServer.error(
                    request.id, -32000, "Phone link is paused. Wait for the owner to resume on the phone before retrying."))
                val task = current ?: Task(UUID.randomUUID().toString(), clock() + MAX_TASK_MS, clock, grant)
                val caller = PhoneCaller(task.sessionId, task.id, UUID.randomUUID().toString(), runLifecycle = 1)
                val work = admit(request, caller, task)
                current = task
                task.busy = true
                Reply(null, work, first, request.name == UPDATE, request.id, task)
            }
            is McpServer.Dispatch.RunEnd, is McpServer.Dispatch.Skills -> Reply(null)
        }
    }

    fun finish(task: Task? = current) {
        if (current === task) task?.busy = false
    }

    /** Seal before cleanup. The old body cannot acquire a successor's lease. */
    private fun retire(task: Task) {
        task.retire()
        current = null
        end(task.sessionId, task.id)
    }

    fun close() {
        if (closed) return
        closed = true
        current?.let(::retire)
    }

    data class Reply(
        val line: String?,
        val work: PhoneCallWork? = null,
        val first: Boolean = false,
        val update: Boolean = false,
        val requestId: Any? = null,
        val task: Task? = null,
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
