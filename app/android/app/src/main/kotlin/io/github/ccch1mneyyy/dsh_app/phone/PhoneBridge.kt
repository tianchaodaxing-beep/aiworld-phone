package io.github.ccch1mneyyy.dsh_app.phone

import android.net.LocalServerSocket
import android.net.LocalSocket
import android.os.Process
import android.system.Os
import android.system.OsConstants
import java.io.ByteArrayOutputStream
import java.io.Closeable
import java.io.InputStream
import java.io.OutputStream
import java.security.MessageDigest
import java.security.SecureRandom
import java.util.Collections
import java.util.concurrent.Executors
import java.util.concurrent.Semaphore
import java.util.concurrent.atomic.AtomicInteger
import kotlin.concurrent.thread

/**
 * The phone bridge: a unix-domain socket in the abstract namespace that the guest relay
 * connects to. proot passes abstract addresses through untranslated (filesystem socket paths are
 * rewritten into the rootfs and may exceed sun_path), so a Node process inside proot reaches it.
 *
 * Every connection must come from this app's uid (SO_PEERCRED) and start with a hello line
 * carrying this launch's token; then it is MCP over newline-delimited JSON-RPC, served by
 * [McpServer]. A per-launch random socket name keeps other apps from squatting it.
 *
 * Same-uid code (anything in the rootfs) gets past transport checks by design: the real gate is the
 * person's tap on the confirmation.
 */
class PhoneBridge(
    private val server: McpServer,
    private val log: (String) -> Unit,
    private val admit: (McpServer.Dispatch.Call) -> PhoneCallWork = { call -> PhoneCallWork({ call.run() }) },
    private val admitEnd: (McpServer.Dispatch.RunEnd) -> EndWork = { EndWork(it.ack()) {} },
    private val skillWork: (McpServer.Dispatch.Skills) -> (() -> String) = { request ->
        { McpServer.error(request.id, McpServer.METHOD_NOT_FOUND, "Skill service unavailable") }
    },
) {
    class EndWork(val reply: String, val finish: () -> Unit)
    @Volatile private var running = false
    private var local: LocalServerSocket? = null
    private val open = Collections.synchronizedSet(HashSet<Closeable>())
    private val calls = Executors.newCachedThreadPool { r -> Thread(r, "dsh-phone-call").apply { isDaemon = true } }
    private val slots = Semaphore(MAX_CONNECTIONS)
    private val authed = AtomicInteger()

    @Volatile var endpoint: PhoneGuest.Endpoint? = null
        private set

    val listening: Boolean get() = running
    /** Connections that passed uid + token since [start] (DSH's probe plus the serving relay). */
    val authenticatedConnections: Int get() = authed.get()

    /** Binds a fresh abstract socket and returns what the relay needs. */
    @Synchronized
    fun start(): PhoneGuest.Endpoint {
        stop()
        val token = hex(32)
        var name: String? = null
        var lastError: Exception? = null
        for (attempt in 0 until 3) {
            val candidate = "dsh-app.phone." + hex(8)
            try {
                local = LocalServerSocket(candidate)
                name = candidate
                break
            } catch (e: Exception) {
                lastError = e
            }
        }
        val socketName = name ?: throw java.io.IOException("Phone abstract socket unavailable", lastError)
        running = true
        authed.set(0)
        val ep = PhoneGuest.Endpoint(socketName, token)
        endpoint = ep
        local?.let { s -> thread(name = "dsh-phone-accept", isDaemon = true) { acceptLocal(s, token) } }
        log("[dsh-app] phone bridge listening on @$socketName")
        return ep
    }

    @Synchronized
    fun stop() {
        if (!running && local == null) return
        running = false
        endpoint = null
        local?.let { s ->
            // close() alone doesn't wake accept() on every Android version: shut the fd down first.
            runCatching { Os.shutdown(s.fileDescriptor, OsConstants.SHUT_RDWR) }
            runCatching { s.close() }
        }
        local = null
        synchronized(open) {
            open.forEach { runCatching { it.close() } }
            open.clear()
        }
    }

    private fun current(token: String): Boolean = running && endpoint?.token == token

    private fun acceptLocal(s: LocalServerSocket, token: String) {
        while (current(token)) {
            val sock: LocalSocket = try {
                s.accept()
            } catch (e: Exception) {
                if (current(token)) log("[dsh-app] phone bridge: accept failed: ${e.message}")
                return
            }
            if (!current(token)) {
                runCatching { sock.close() }
                return
            }
            val uid = try {
                sock.peerCredentials.uid
            } catch (_: Exception) {
                -1
            }
            if (uid != Process.myUid()) {
                log("[dsh-app] phone bridge: refused a connection from uid $uid")
                runCatching { sock.close() }
                continue
            }
            serve(sock, sock.inputStream, sock.outputStream, token) { ms -> runCatching { sock.soTimeout = ms } }
        }
    }

    private fun serve(sock: Closeable, raw: InputStream, output: OutputStream, token: String, timeout: (Int) -> Unit) {
        val input = java.io.BufferedInputStream(raw)
        // Admission and stop's socket sweep share one launch boundary.
        val admitted = synchronized(this) {
            if (!current(token) || !slots.tryAcquire()) false
            else { open += sock; true }
        }
        if (!admitted) {
            runCatching { sock.close() }
            return
        }
        thread(name = "dsh-phone-conn", isDaemon = true) {
            try {
                timeout(HELLO_TIMEOUT_MS)
                val hello = readLine(input, MAX_HELLO) ?: return@thread
                if (!helloOk(hello, token)) {
                    log("[dsh-app] phone bridge: bad token, connection closed")
                    return@thread
                }
                synchronized(this@PhoneBridge) {
                    if (!current(token)) return@thread
                    authed.incrementAndGet()
                }
                timeout(0)
                val lock = Object()
                fun send(line: String) {
                    synchronized(lock) {
                        output.write((line + "\n").toByteArray(Charsets.UTF_8))
                        output.flush()
                    }
                }
                while (current(token)) {
                    val line = readLine(input, MAX_LINE) ?: break
                    if (!current(token)) break
                    when (val d = server.dispatch(line)) {
                        McpServer.Dispatch.None -> Unit
                        is McpServer.Dispatch.Reply -> send(d.line)
                        is McpServer.Dispatch.Skills -> {
                            val work = synchronized(this@PhoneBridge) { if (current(token)) skillWork(d) else null } ?: break
                            calls.execute { val reply = work(); runCatching { send(reply) } }
                        }
                        is McpServer.Dispatch.RunEnd -> {
                            val finish = synchronized(this@PhoneBridge) {
                                if (current(token)) admitEnd(d) else null
                            } ?: break
                            // Cleanup is scheduled before ACK: a failed write must not strand an
                            // accepted end intent. ACK means admission is fenced, not work drained.
                            calls.execute { finish.finish() }
                            send(finish.reply)
                        }
                        is McpServer.Dispatch.Call -> {
                            // Admission and stop share the launch lock; queued work carries its epoch.
                            val invoke = synchronized(this@PhoneBridge) {
                                if (current(token)) admit(d) else null
                            } ?: break
                            // The timer commits a reply only. Socket writes stay on the existing
                            // pool; the original call body retains its resource/drain ownership.
                            invoke.schedule(deadlines) { reply -> calls.execute { runCatching { send(reply) } } }
                            calls.execute { runCatching { invoke.run()?.let(::send) } }
                        }
                    }
                }
            } catch (_: Exception) {
            } finally {
                open -= sock
                runCatching { sock.close() }
                slots.release()
            }
        }
    }

    companion object {
        const val MAX_CONNECTIONS = 8
        const val HELLO_TIMEOUT_MS = 10_000
        const val MAX_HELLO = 4096
        const val MAX_LINE = 4 * 1024 * 1024

        private val deadlines = java.util.concurrent.ScheduledThreadPoolExecutor(1) { r ->
            Thread(r, "dsh-phone-deadline").apply { isDaemon = true }
        }.apply { removeOnCancelPolicy = true }
        private val random = SecureRandom()

        fun hex(bytes: Int): String {
            val b = ByteArray(bytes)
            random.nextBytes(b)
            return b.joinToString("") { "%02x".format(it) }
        }

        /** `{"dshPhone":1,"token":"…"}` with this launch's token (constant-time compare). */
        fun helloOk(line: String, token: String): Boolean {
            val m = try {
                Json.parse(line) as? Map<*, *>
            } catch (_: Exception) {
                null
            } ?: return false
            val got = m["token"] as? String ?: return false
            return MessageDigest.isEqual(got.toByteArray(Charsets.UTF_8), token.toByteArray(Charsets.UTF_8))
        }

        /** One `\n`-terminated UTF-8 line, at most [max] bytes; null at end of stream. */
        fun readLine(input: InputStream, max: Int): String? {
            val buf = ByteArrayOutputStream()
            while (true) {
                val b = input.read()
                if (b < 0) return if (buf.size() == 0) null else buf.toString("UTF-8")
                if (b == '\n'.code) return buf.toString("UTF-8").removeSuffix("\r")
                if (buf.size() >= max) throw java.io.IOException("line too long")
                buf.write(b)
            }
        }
    }
}
