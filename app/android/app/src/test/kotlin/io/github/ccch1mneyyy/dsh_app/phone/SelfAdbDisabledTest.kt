package io.github.ccch1mneyyy.dsh_app.phone

import android.content.ContextWrapper
import io.github.ccch1mneyyy.dsh_app.phone.background.AdbStarter
import io.github.ccch1mneyyy.dsh_app.phone.shell.ShellAdbBackend
import org.junit.Assert.*
import org.junit.Test

class SelfAdbDisabledTest {
    private val context = ContextWrapper(null)

    @Test fun backgroundCannotPairOrConnectEvenWithAnExplicitPort() {
        val adb = AdbStarter(context) { fail("disabled ADB must not publish a change") }
        assertEquals(false, adb.status().map()["paired"])
        assertEquals(false, adb.status().map()["connected"])
        assertEquals(false, adb.startPairing()["ok"])
        assertEquals(false, adb.pair("fixture", 34567)["ok"])
        assertNull(adb.connect(port = 34567, whenAvailable = { fail("disabled ADB became available") }))
    }

    @Test fun androidShellAlsoRefusesSelfAdb() {
        val adb = ShellAdbBackend(context) { fail("disabled ADB must not publish a change") }
        assertEquals(false, adb.status()["paired"])
        assertEquals("disabled", adb.startPairing()["errorCode"])
        assertEquals("disabled", adb.pair("fixture", 34567) { true }["errorCode"])
        val result = adb.connect(34567) { true }
        assertEquals("disabled", result.errorCode)
        assertNull(result.link)
    }
}
