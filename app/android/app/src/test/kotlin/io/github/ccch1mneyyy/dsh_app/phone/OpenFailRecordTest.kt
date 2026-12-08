package io.github.ccch1mneyyy.dsh_app.phone

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Test

class OpenFailRecordTest {
    @Test fun aMatchingFrontWritesNothing() {
        assertNull(OpenFailRecord.line("com.android.calculator2", "com.android.calculator2", true, true, "start-ok"))
    }

    @Test fun aDifferentFrontKeepsOnlyPackagesAndTokens() {
        val line = OpenFailRecord.line(
            "com.android.calculator2", "com.jingdong.app.mall", false, true, "start-ok")
        assertEquals(
            "open-fail front=com.jingdong.app.mall overlay=no a11y=yes system=start-ok target=com.android.calculator2 " +
                "via=unknown trampoline=unused resend=none",
            line)
    }

    @Test fun anUnknownFrontAndOverlayStayUnknown() {
        val line = OpenFailRecord.line("com.android.calculator2", null, null, false, "start-ok-review")
        assertEquals(
            "open-fail front=unknown overlay=unknown a11y=no system=start-ok-review target=com.android.calculator2 " +
                "via=unknown trampoline=unused resend=none",
            line)
    }

    @Test fun screenTextAndAccountsNeverEnterTheLine() {
        val page = "订单 13800138000 验证码 123456 账号 user@shop.com"
        val line = OpenFailRecord.line("com.android.calculator2", page, true, true, page)
        assertEquals(
            "open-fail front=unknown overlay=yes a11y=yes system=unknown target=com.android.calculator2 " +
                "via=unknown trampoline=unused resend=none",
            line)
        assertFalse(line!!.contains("13800138000"))
        assertFalse(line.contains("123456"))
        assertFalse(line.contains("user@shop.com"))
        assertFalse(line.contains("订单"))
    }

    @Test fun aNumberOrCodeIsNotTakenForAPackage() {
        val line = OpenFailRecord.line("13800138000", "123456", false, true, "13800138000")
        assertEquals(
            "open-fail front=unknown overlay=no a11y=yes system=unknown target=unknown via=unknown trampoline=unused resend=none",
            line)
    }

    @Test fun theWindowWayItsRelayAndTheReSendAreWritten() {
        // The Honor case of 2026-12-09, as the line would now read after a re-send.
        val line = OpenFailRecord.line("com.hihonor.calculator", "com.tencent.mm", true, true, "start-ok",
            via = LaunchVia.WINDOW, relayRan = true, resend = LaunchVia.APP)
        assertEquals(
            "open-fail front=com.tencent.mm overlay=yes a11y=yes system=start-ok target=com.hihonor.calculator " +
                "via=window trampoline=ran resend=app",
            line)
    }

    @Test fun anAppStartWithoutAWindowSaysSo() {
        val line = OpenFailRecord.line("com.hihonor.calculator", "com.tencent.mm", false, true, "start-ok",
            via = LaunchVia.APP)
        assertEquals(
            "open-fail front=com.tencent.mm overlay=no a11y=yes system=start-ok target=com.hihonor.calculator " +
                "via=app trampoline=unused resend=none",
            line)
    }

    @Test fun aRelayThatNeverCameIsWrittenUnrun() {
        val line = OpenFailRecord.line("com.hihonor.calculator", "com.tencent.mm", true, true, "start-ok",
            via = LaunchVia.WINDOW, relayRan = false, resend = LaunchVia.APP)
        assertEquals(true, line!!.endsWith(" via=window trampoline=unrun resend=app"))
    }

    @Test fun aReSendThatLandedIsWrittenAsResentWithTheFirstFront() {
        val line = OpenFailRecord.resentLine("com.hihonor.calculator", "com.tencent.mm", true, true, "start-ok",
            via = LaunchVia.WINDOW, relayRan = false, resend = LaunchVia.APP)
        assertEquals(
            "open-resent front=com.tencent.mm overlay=yes a11y=yes system=start-ok target=com.hihonor.calculator " +
                "via=window trampoline=unrun resend=app",
            line)
    }

    @Test fun theResentLineKeepsOnlyPackagesToo() {
        val page = "验证码 123456"
        val line = OpenFailRecord.resentLine(page, page, null, false, page,
            via = null, relayRan = null, resend = LaunchVia.WINDOW)
        assertEquals(
            "open-resent front=unknown overlay=unknown a11y=no system=unknown target=unknown " +
                "via=unknown trampoline=unused resend=window",
            line)
    }
}
