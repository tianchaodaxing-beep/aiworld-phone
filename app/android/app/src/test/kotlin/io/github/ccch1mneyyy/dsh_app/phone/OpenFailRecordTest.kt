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
            "open-fail front=com.jingdong.app.mall overlay=no a11y=yes system=start-ok target=com.android.calculator2",
            line)
    }

    @Test fun anUnknownFrontAndOverlayStayUnknown() {
        val line = OpenFailRecord.line("com.android.calculator2", null, null, false, "start-ok-review")
        assertEquals(
            "open-fail front=unknown overlay=unknown a11y=no system=start-ok-review target=com.android.calculator2",
            line)
    }

    @Test fun screenTextAndAccountsNeverEnterTheLine() {
        val page = "订单 13800138000 验证码 123456 账号 user@shop.com"
        val line = OpenFailRecord.line("com.android.calculator2", page, true, true, page)
        assertEquals(
            "open-fail front=unknown overlay=yes a11y=yes system=unknown target=com.android.calculator2",
            line)
        assertFalse(line!!.contains("13800138000"))
        assertFalse(line.contains("123456"))
        assertFalse(line.contains("user@shop.com"))
        assertFalse(line.contains("订单"))
    }

    @Test fun aNumberOrCodeIsNotTakenForAPackage() {
        val line = OpenFailRecord.line("13800138000", "123456", false, true, "13800138000")
        assertEquals("open-fail front=unknown overlay=no a11y=yes system=unknown target=unknown", line)
    }
}
